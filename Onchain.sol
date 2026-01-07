pragma solidity ^0.8.0;

contract OnchainRiddle {
    struct Riddle {
        string riddle;        
        bytes32 answerHash;   
        address winner;       
        bool isActive;        
        uint256 timestamp;    
        uint256 prize;        
    }

    
    mapping(uint256 => Riddle) public riddles;
    uint256 public riddleCounter;
    address public bot;

    event NewRiddle(uint256 indexed riddleId, string riddle, uint256 prize);
    event RiddleSolved(uint256 indexed riddleId, address winner, uint256 prize);
    event ContractFunded(address funder, uint256 amount);

    modifier onlyBot() {
        require(msg.sender == bot, "Only the bot can perform this action");
        _;
    }

    constructor() {
        bot = msg.sender;
    }

    receive() external payable {
        emit ContractFunded(msg.sender, msg.value);
    }

    function hash(string memory _message) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(_message));
    }

    function setRiddle(string memory _riddle, bytes32 _answerHash, uint256 _prizeAmount) external onlyBot {
        require(address(this).balance >= _prizeAmount, "Insufficient contract balance for prize");

        if (riddleCounter > 0) {
            require(!riddles[riddleCounter].isActive, "Previous riddle is still active");
        }

        riddleCounter++;

        riddles[riddleCounter] = Riddle({
            riddle: _riddle,
            answerHash: _answerHash,
            winner: address(0),
            isActive: true,
            timestamp: block.timestamp,
            prize: _prizeAmount
        });

        emit NewRiddle(riddleCounter, _riddle, _prizeAmount);
    }

    function submitAnswer(string memory _answer) external {
        require(riddleCounter > 0, "No riddles created yet");

        Riddle storage currentRiddle = riddles[riddleCounter];

        require(currentRiddle.isActive, "Riddle is already solved or inactive");

        require(keccak256(abi.encodePacked(_answer)) == currentRiddle.answerHash, "Incorrect answer");

        currentRiddle.isActive = false;
        currentRiddle.winner = msg.sender;

        emit RiddleSolved(riddleCounter, msg.sender, currentRiddle.prize);

        (bool success, ) = payable(msg.sender).call{value: currentRiddle.prize}("");
        require(success, "Transfer failed");
    }

    function getRiddle(uint256 _riddleId) external view returns (
        string memory riddle,
        bool isActive,
        address winner,
        uint256 timestamp,
        uint256 prize
    ) {
        Riddle memory r = riddles[_riddleId];
        return (r.riddle, r.isActive, r.winner, r.timestamp, r.prize);
    }

    function getContractBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
