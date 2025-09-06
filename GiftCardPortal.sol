// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts/proxy/utils/UUPSUpgradeable.sol";

contract GiftCardPortal is Initializable, ERC1155, AccessControl, ReentrancyGuard, UUPSUpgradeable {
    
    // --- Roles ---
    bytes32 public constant CASHIER_ROLE = keccak256("CASHIER_ROLE");
    bytes32 public constant ADMIN_ROLE = DEFAULT_ADMIN_ROLE;

    // --- State Variables ---
    enum Status { Inactive, Active, Redeemed }
    
    struct Card {
        uint256 value;
        Status status;
    }

    mapping(uint256 => Card) public cards;

    // --- Events ---
    event CardIssued(uint256 indexed id, address indexed to, uint256 value);
    event CardActivated(uint256 indexed id, address indexed cashier);
    event CardRedeemed(uint256 indexed id, address indexed owner);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize() initializer public {
        __ERC1155_init("");
        __AccessControl_init();
        __ReentrancyGuard_init();
        __UUPSUpgradeable_init();

        _grantRole(ADMIN_ROLE, msg.sender);
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyRole(ADMIN_ROLE) {}

    // --- Core Functions ---

    /**
     * @notice Issues a new gift card. Can only be called by an admin.
     * @param to The recipient of the gift card token.
     * @param id The unique ID for the new gift card.
     * @param value The monetary value of the card.
     */
    function issueCard(address to, uint256 id, uint256 value) external onlyRole(ADMIN_ROLE) {
        require(value > 0, "GiftCard: Value must be greater than zero");
        require(cards[id].value == 0, "GiftCard: ID already issued");

        cards[id] = Card(value, Status.Inactive);
        _mint(to, id, 1, "");

        emit CardIssued(id, to, value);
    }

    /**
     * @notice Activates an issued card. Can only be called by a cashier.
     * @param id The ID of the card to activate.
     */
    function activateCard(uint256 id) external onlyRole(CASHIER_ROLE) {
        require(cards[id].status == Status.Inactive, "GiftCard: Not in inactive state");
        cards[id].status = Status.Active;

        emit CardActivated(id, msg.sender);
    }

    /**
     * @notice Redeems a gift card. Can only be called by the token owner.
     * @param id The ID of the card to redeem.
     */
    function redeemCard(uint256 id) external nonReentrant {
        require(balanceOf(msg.sender, id) > 0, "GiftCard: Caller is not the owner");
        require(cards[id].status == Status.Active, "GiftCard: Not in active state");

        cards[id].status = Status.Redeemed;
        _burn(msg.sender, id, 1);

        emit CardRedeemed(id, msg.sender);
    }

    /**
     * @notice Retrieves the current status of a gift card.
     * @param id The ID of the card to query.
     * @return The current status enum (Inactive, Active, Redeemed).
     */
    function getCardStatus(uint256 id) external view returns (Status) {
        return cards[id].status;
    }
}

