// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

// import "@openzepp/contracts/security/ReentrancyGuard.sol";
// import "https://raw.githubusercontent.com/OpenZeppelin/openzeppelin-contracts/master/contracts/security/ReentrancyGuard.sol";

error NPCNotFound();
error NotOwner();
error PleaseInputName();
error PleaseInputPersonality();
error InputHigherTip();
error MessageTooLong();
error TipTooSmall();


contract AI_NPC  {

  struct NPC {
    string name;              // "Sage", "Pixel", "Echo"
    string description;       // bio
    string personality;       // AI prompt template
    uint256 totalTips;        // Lifetime tips received (social proof)
    bool isActive;            
    address npcCreator;          
}

struct UserInteraction {
    address user;
    string messageHash; //genenrated message hash here
    uint256 timestamp;
    uint256 tipAmount;
    uint256 npcId;
}

NPC[] public npcs;
UserInteraction[] public userInteractions;

mapping(address => uint256) public totalTipsSent;

//safe declration & limits
uint256 public maxNumberTextLength = 500;
address public owner;

uint256 public minimumTips = 0.001 ether;
uint256 public platformFeePercent = 500; //5%


event NPCCreated(uint256 indexed createdNpcId, string name, string personality, address indexed npcCreator);
event NPCInteraction(uint256 indexed interactionId, uint256 indexed npcId, address indexed user, uint256 tipAmount, string messageHash, uint256 timeStamp);
event DistributeTips(uint256 indexed npcId, uint256 tipAmount);

  
  constructor() {
    owner = msg.sender;
  }

 modifier npcActive(uint256 _npcById) {
   if (_npcById >= npcs.length || !npcs[_npcById].isActive) {
     revert NPCNotFound();
   }
    _;
 }

 modifier onlyOwner() {
  if (owner != msg.sender) {
    revert NotOwner();
  }
  _;
 }

function createNPC(string memory _name, string memory _description, string memory _personality) public {

    if (bytes(_name).length <= 0) {
      revert PleaseInputName();
    }

    if (bytes(_personality).length <= 0) {
      revert PleaseInputPersonality();
    }

    uint256 createdNpcId = npcs.length;
    NPC memory createdNPC = NPC({
        name: _name,
        description: _description,
        personality: _personality,
        npcCreator: msg.sender,
        totalTips: 0,
        isActive: true
    });

 npcs.push(createdNPC);
 emit NPCCreated(createdNpcId, _name, _personality, msg.sender);
}

function interactNPC(uint256 _npcId, string memory _messageHash) public payable npcActive(_npcId)  {
  if (msg.value <= minimumTips) {
    revert InputHigherTip();
  }

  if (bytes(_messageHash).length > maxNumberTextLength) {
    revert MessageTooLong();
  }

  uint256 interactionId = userInteractions.length;
  UserInteraction memory newUserInteraction = UserInteraction({
    user: msg.sender,
    messageHash: _messageHash,
    tipAmount: msg.value,
    npcId: _npcId,
    timestamp: block.timestamp
  });


   npcs[_npcId].totalTips += msg.value;           // Track NPC earnings
  totalTipsSent[msg.sender] += msg.value;   

  userInteractions.push(newUserInteraction);
  _distributeTips(msg.value, _npcId);
  emit NPCInteraction(interactionId, _npcId, msg.sender, msg.value, _messageHash, block.timestamp);
}

function _distributeTips(uint256 _tipAmount, uint256 _npcId) private  {
  uint256 platformShare = (_tipAmount * platformFeePercent) / 10000;
  uint256 npcCreatorShare = _tipAmount - platformShare;

  // if (msg.value <= minimumTips) {
  //   revert TipTooSmall();
  // }

  if (platformShare > 0) {
    (bool sent, ) = owner.call{value: platformShare}("");
      require(sent, "Failed to send Transaction");
  }

  address npcCreator = npcs[_npcId].npcCreator;
  (bool success, ) = npcCreator.call{value: npcCreatorShare}("");
  require(success, "Failed to send Transaction");

  emit DistributeTips(_npcId, npcCreatorShare);
}

function getAllCreatedNPC() public view returns(uint256) {
    return npcs.length;
}

}