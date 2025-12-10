// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {ERC721} from "../lib/openzeppelin-contracts/contracts/token/ERC721/ERC721.sol";
import {ReentrancyGuard} from "../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";

/**
 * This is an NFT TicketMaster smart contract.
 * This contract allows users to buy tickets for listed events.
 * When a user buys a ticket for an event, they receive an NFT which
 serves as the ticket of the event.
 * A user can only buy one ticket per event.
 * An event can only be added/listed by the owner of the contract.
 * All payments for tickets are sent to the contract.
 * Withdrawals of Eth can only be made by the owner.
 * @title Nft event ticket master
 * @author Southrays
 * @notice Users receive tickets in NFT form
 */
contract NftTicketMaster is ERC721, ReentrancyGuard {
    ///////////////////////////
    /////     Errors     /////
    /////////////////////////
    error MustBeOwner();
    error InvalidAmount();
    error InvalidSeat();
    error InvalidEvent();
    error AddMoreTickets();
    error UserHasAlreadyBought();
    error EventHasBeenSoldOut();
    error SeatHasAlreadyBeenTaken();
    error WithdrawalFailed();



    //////////////////////////////////////
    /////     Type Declarations     /////
    ////////////////////////////////////
    struct EventDetails {
        uint256 id;
        string name;
        uint256 cost;
        uint256 availableTickets;
        uint256 maxTickets;
        string date;
        string time;
        string location;
    }



    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    address public immutable i_owner;
    uint256 public s_totalEvents;
    uint256 public s_totalNftSupply;
    mapping (uint256 eventId => EventDetails eventDetails) public s_events;
    mapping (uint256 eventId => mapping (uint256 seats => address takenBy)) public s_seats;
    mapping (uint256 eventId => mapping (address user => bool)) public s_hasBoughtTicket;
    mapping (uint256 eventId => mapping (uint256 seat => bool)) public s_isSeatTaken;
    mapping (uint256 eventId => uint256[] takenSeats) public s_seatsTaken;

    mapping (uint256 token => uint256 event ) public s_tokenToEvent;
    mapping (uint256 token => uin256t seat ) public s_tokenToSeat;



    ///////////////////////////
    /////     Events     /////
    /////////////////////////
    event EventCreated(
        string indexed name, 
        uint256 cost, 
        string indexed date, 
        string indexed location
    );


    event TicketBought(
        uint256 indexed eventId, 
        uint256 indexed tokenId, 
        uint256 indexed seatNumber, 
        address indexed BoughtBy
    );



    ////////////////////////////////
    /////     Constructor     /////
    //////////////////////////////
    constructor(
        string memory _name, 
        string memory _symbol
    ) ERC721(_name, _symbol) {
        i_owner = msg.sender;
        s_totalEvents = 0;
        s_totalNftSupply = 0;
    }



    /////////////////////////////
    /////     Modifier     /////
    ///////////////////////////
    modifier onlyOwner() {
        if (i_owner != msg.sender) revert MustBeOwner();
        _;
    }



    /////////////////////////////////////
    /////     Public Functions     /////
    ///////////////////////////////////
    /**
     * This is the function that enables the addition of a new event.
     * An event can only be added by the owner of the contract (i_owner).
     * Once a new event has been created, The event is then added to the mapping of events.
     * The added event is then emitted.
     * @param _name This is the name/title of the event.
     * @param _cost This is how much Eth it costs to buy a ticket.
     * @param _maxTickets This is the totak supply of tickets/seats for this event.
     * @param _date This is the date of the event.
     * @param _time This is the time of the event.
     * @param _location This is the location of the event.
     */
    function addEvent(
        string memory _name, 
        uint256 _cost, 
        uint256 _maxTickets, 
        string memory _date, 
        string memory _time, 
        string memory _location
    ) public onlyOwner {
        if (_maxTickets <= 0) revert AddMoreTickets();

        s_totalEvents++;

        EventDetails memory newEvent = EventDetails(
            s_totalEvents, 
            _name, 
            _cost, 
            _maxTickets, 
            _maxTickets, 
            _date, 
            _time, 
            _location
        );

        s_events[s_totalEvents] = newEvent;
        emit EventCreated(_name, _cost, _date, _location);
    }


    ///////////////////////////////////////
    /////     External Functions     /////
    /////////////////////////////////////
    /**
     * This function allows a user to buy a ticket for a listed event.
     * When the user buys a ticket, an Nft ticket of the event is minted
     for the user.
     * The user can specify the exact seat number they want, and if the
     seat is still available at the event, the user can then pay for the seat.
     * A user can only pay for one seat.
     * Once a user pays for a seat, the available tickets/seats for that event
     is reduced by one.
     * The exact seat number the user bought is then added to the array of bought
     seats.
     * The total supply of NFT is increased by 1.
     The purchase is emmitted.
     * @param _id The id of the event the user wants to buy.
     * @param _seatNumber The seat number the user wants at the event.
     */
    function buyEventTicket(uint256 _id, uint256 _seatNumber) external payable returns (uint256) {
        if (_id == 0 || _id > s_totalEvents) revert InvalidEvent();
        EventDetails storage eventDetails = s_events[_id];
        if (_seatNumber == 0 || _seatNumber > eventDetails.maxTickets) revert InvalidSeat();
        if (msg.value != eventDetails.cost) revert InvalidAmount();
        if (eventDetails.availableTickets == 0) revert EventHasBeenSoldOut();
        if (s_isSeatTaken[_id][_seatNumber]) revert SeatHasAlreadyBeenTaken();
        if (s_hasBoughtTicket[_id][msg.sender]) revert UserHasAlreadyBought();

        s_hasBoughtTicket[_id][msg.sender] = true;
        s_isSeatTaken[_id][_seatNumber] = true;
        eventDetails.availableTickets -= 1;
        s_seats[_id][_seatNumber] = msg.sender;
        s_seatsTaken[_id].push(_seatNumber);
        s_totalNftSupply++;

        s_tokenToEvent[s_totalNftSupply] = 

        _safeMint(msg.sender, s_totalNftSupply);
        emit TicketBought(eventDetails.id, s_totalNftSupply, _seatNumber, msg.sender);
        return s_totalNftSupply;
    }

    /**
     * This function allows the owner of the contract to withdraw the Eth that
     has been deposited by users who bought tickets.
     */
    function withdraw() external onlyOwner nonReentrant returns (bool) {
        (bool success, ) = payable(i_owner).call{value: address(this).balance}("");
        if (!success) revert WithdrawalFailed();
        return success;
    }



    //////////////////////////////////////////
    /////     Pure & View Functions     /////
    ////////////////////////////////////////
    /**
     * This function gives the user details about a specific event.
     * @param _id The id of the specific event.
     */
    function getEvent(uint256 _id) public view returns (EventDetails memory) {
        return s_events[_id];
    }


    /**
     * This function returns all the seats that have been bought in a specific event.
     * @param _id The id of the specific event.
     */
    function getBoughtSeats(uint256 _id) public view returns (uint256[] memory) {
        return s_seatsTaken[_id];
    }
}