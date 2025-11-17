// SPDX-Licene-Identifier : MIT

pragma solidity 0.8.19;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

contract Raffle is VRFConsumerBaseV2Plus{

    error Raffle_SendMoreRaffle(); // custom error is much more gas efficient
    error Raffle_TransferFailed();

    uint16 private constant REQUEST_CONFIRMATIONS =3;
    uint32 private constant NUM_WORDS = 1;
    uint256 private immutable i_entranceFee;
    uint256 private immutable i_subscriptionId;
    uint256 private immutable i_interval;
    uint256 private s_lastTimeStamp;
    bytes32 private immutable i_keyHash;
    address payable[] private s_players;
    uint32 private immutable i_callbackGasLimit;
    address private s_recentWinner;

    event RaffleEntered(address indexed player);

    constructor(uint256 entranceFee, uint256 interval, address vrfCoordinator, bytes32 gasLane, uint256 subscriptionId, uint32 callbackGasLimit)
    VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        i_interval = interval;
        s_lastTimeStamp = block.timestamp;
        i_keyHash = gasLane;
        i_subscriptionId = subscriptionId;
        i_callbackGasLimit = callbackGasLimit;

    }

    function enterRaffle() external payable{
        // require(msg.value >= i_entranceFee, "Not enough ETH");
        if(msg.value < i_entranceFee) {
            revert Raffle_SendMoreRaffle();
        }
        // require(msg.value >= i_entranceFee, SendMoreRaffle)
        s_players.push(payable(msg.sender));
        emit RaffleEntered(msg.sender);
    }
    function pickWinner() external {
        if((block.timestamp - s_lastTimeStamp) < i_interval){ //block.timestamp - currenttime 
            revert();
        }
        
        VRFV2PlusClient.RandomWordsRequest memory request = VRFV2PlusClient.RandomWordsRequest({
            keyHash: i_keyHash,
            subId: i_subscriptionId,
            requestConfirmations: REQUEST_CONFIRMATIONS,
            callbackGasLimit: i_callbackGasLimit,
            numWords: NUM_WORDS,
            extraArgs: VRFV2PlusClient._argsToBytes(VRFV2PlusClient.ExtraArgsV1({nativePayment: false}))
        });
        
        uint256 requestId = s_vrfCoordinator.requestRandomWords(request);
        
    }

    function fulfillRandomWords(uint256 requestId, uint256[] calldata randomwords) internal override {
        uint256 indexofWinner = randomWords[0] % s_players.length;
        address payable recentWinner = s_players[indexofWinner];
        s_recentWinner = recentWinner;
        (bool success,) = recentWinner.call{value: address(this)balance}("");
        if(!success) {
            revert Raffle_TransferFailed();
        }
    }
    function getEntranceFee() external view returns(uint256) {
        return i_entranceFee;    
    }

}