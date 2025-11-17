// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "forge-std/Test.sol";
import "../src/SkyhuntersAccessControl.sol";
import "../src/SkyhuntersProposal.sol";
import "../src/SkyhuntersMarkets.sol";
import "../src/SkyhuntersCouncil.sol";
import "../src/SkyhuntersLibrary.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockMONA is ERC20 {
    constructor() ERC20("Monavale", "MONA") {
        _mint(msg.sender, 1000000 * 10 ** 18);
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

contract MockRoleToken is ERC20 {
    constructor(string memory name, string memory symbol) ERC20(name, symbol) {}

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

contract SkyhuntersTestBase is Test {
    SkyhuntersAccessControl public accessControl;
    SkyhuntersProposal public proposal;
    SkyhuntersMarkets public markets;
    SkyhuntersCouncil public council;
    MockMONA public mona;
    MockRoleToken public creatorToken;
    MockRoleToken public proposerToken;
    MockRoleToken public councilToken;
    MockRoleToken public blacklisterToken;

    address public admin = address(0x1);
    address public creator1 = address(0x2);
    address public creator2 = address(0x3);
    address public proposer1 = address(0x4);
    address public proposer2 = address(0x5);
    address public disputer1 = address(0x6);
    address public councilMember1 = address(0x7);
    address public councilMember2 = address(0x8);
    address public councilMember3 = address(0x9);
    address public blacklister1 = address(0xa);
    address public trader1 = address(0xb);
    address public trader2 = address(0xc);
    address public protocol = address(0x878);

    uint256 public constant DISPUTE_WINDOW = 1 days;
    uint256 public constant COUNCIL_WINDOW = 2 days;
    uint256 public constant VOTING_PERIOD = 3 days;
    uint256 public constant QUORUM_THRESHOLD = 2;
    uint256 public constant PROTOCOL_FEE = 200;
    uint256 public constant INITIAL_MONA = 10000 * 10 ** 18;
    uint256 public constant ROLE_TOKEN_AMOUNT = 1 * 10 ** 18;

    function setUp() public virtual {
        vm.startPrank(admin);

        mona = new MockMONA();
        creatorToken = new MockRoleToken("Creator Token", "CRT");
        proposerToken = new MockRoleToken("Proposer Token", "PRT");
        councilToken = new MockRoleToken("Council Token", "CNT");
        blacklisterToken = new MockRoleToken("Blacklister Token", "BLT");

        accessControl = new SkyhuntersAccessControl(address(mona));

        proposal = new SkyhuntersProposal(
            address(accessControl),
            DISPUTE_WINDOW,
            COUNCIL_WINDOW
        );

        council = new SkyhuntersCouncil(
            address(accessControl),
            address(proposal),
            protocol,
            VOTING_PERIOD,
            QUORUM_THRESHOLD
        );

        markets = new SkyhuntersMarkets(
            address(accessControl),
            address(proposal),
            address(council),
            PROTOCOL_FEE,
            DISPUTE_WINDOW
        );

        proposal.setMarkets(address(markets));
        council.setMarkets(address(markets));
        markets.setProposal(address(proposal));
        markets.setCouncil(address(council));
        proposal.setCouncil(address(council));

        SkyhuntersLibrary.TokenRequirement[]
            memory creatorReqs = new SkyhuntersLibrary.TokenRequirement[](1);
        creatorReqs[0] = SkyhuntersLibrary.TokenRequirement({
            minAmount: ROLE_TOKEN_AMOUNT,
            tokenAddress: address(creatorToken),
            isNFT: false
        });
        accessControl.setRoleRequirements(
            SkyhuntersLibrary.Role.CREATOR,
            1,
            creatorReqs
        );

        SkyhuntersLibrary.TokenRequirement[]
            memory proposerReqs = new SkyhuntersLibrary.TokenRequirement[](1);
        proposerReqs[0] = SkyhuntersLibrary.TokenRequirement({
            minAmount: ROLE_TOKEN_AMOUNT,
            tokenAddress: address(proposerToken),
            isNFT: false
        });
        accessControl.setRoleRequirements(
            SkyhuntersLibrary.Role.PROPOSER,
            1,
            proposerReqs
        );

        SkyhuntersLibrary.TokenRequirement[]
            memory councilReqs = new SkyhuntersLibrary.TokenRequirement[](1);
        councilReqs[0] = SkyhuntersLibrary.TokenRequirement({
            minAmount: ROLE_TOKEN_AMOUNT,
            tokenAddress: address(councilToken),
            isNFT: false
        });
        accessControl.setRoleRequirements(
            SkyhuntersLibrary.Role.COUNCIL,
            1,
            councilReqs
        );

        SkyhuntersLibrary.TokenRequirement[]
            memory blacklisterReqs = new SkyhuntersLibrary.TokenRequirement[](
                1
            );
        blacklisterReqs[0] = SkyhuntersLibrary.TokenRequirement({
            minAmount: ROLE_TOKEN_AMOUNT,
            tokenAddress: address(blacklisterToken),
            isNFT: false
        });
        accessControl.setRoleRequirements(
            SkyhuntersLibrary.Role.BLACKLISTER,
            1,
            blacklisterReqs
        );

        creatorToken.mint(creator1, ROLE_TOKEN_AMOUNT);
        creatorToken.mint(creator2, ROLE_TOKEN_AMOUNT);
        proposerToken.mint(proposer1, ROLE_TOKEN_AMOUNT);
        proposerToken.mint(proposer2, ROLE_TOKEN_AMOUNT);
        councilToken.mint(councilMember1, ROLE_TOKEN_AMOUNT);
        councilToken.mint(councilMember2, ROLE_TOKEN_AMOUNT);
        councilToken.mint(councilMember3, ROLE_TOKEN_AMOUNT);
        blacklisterToken.mint(blacklister1, ROLE_TOKEN_AMOUNT);

        mona.mint(proposer1, INITIAL_MONA);
        mona.mint(proposer2, INITIAL_MONA);
        mona.mint(disputer1, INITIAL_MONA);
        mona.mint(creator1, INITIAL_MONA);
        mona.mint(creator2, INITIAL_MONA);
        mona.mint(trader1, INITIAL_MONA);
        mona.mint(trader2, INITIAL_MONA);

        vm.stopPrank();

        vm.prank(proposer1);
        mona.approve(address(proposal), type(uint256).max);

        vm.prank(proposer2);
        mona.approve(address(proposal), type(uint256).max);

        vm.prank(disputer1);
        mona.approve(address(proposal), type(uint256).max);

        vm.prank(creator1);
        mona.approve(address(markets), type(uint256).max);

        vm.prank(creator2);
        mona.approve(address(markets), type(uint256).max);

        vm.prank(trader1);
        mona.approve(address(markets), type(uint256).max);

        vm.prank(trader2);
        mona.approve(address(markets), type(uint256).max);
    }

    function _createBasicMarket(address creator) internal returns (uint256) {
        vm.prank(creator);
        markets.createMarket(
            "ipfs://test-market",
            block.timestamp + 7 days,
            10000,
            100,
            9900,
            SkyhuntersLibrary.InitialLiquidity({
                initialLiquidity: 0,
                initialBuyPrice: 0,
                initialSellPrice: 0,
                initialAnswer: 0
            })
        );
        return markets.getMarketCount();
    }

    function _createMarketWithLiquidity(
        address creator,
        uint256 liquidity,
        uint256 buyPrice,
        uint256 sellPrice,
        uint8 answer
    ) internal returns (uint256) {
        vm.prank(creator);
        markets.createMarket(
            "ipfs://test-market-with-liquidity",
            block.timestamp + 7 days,
            10000,
            100,
            9900,
            SkyhuntersLibrary.InitialLiquidity({
                initialLiquidity: liquidity,
                initialBuyPrice: buyPrice,
                initialSellPrice: sellPrice,
                initialAnswer: answer
            })
        );
        return markets.getMarketCount();
    }
}
