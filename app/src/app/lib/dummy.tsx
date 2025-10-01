import { Market } from "../components/Common/types/common.types";

export const DUMMY_MARKETS: Market[] = [
  {
    marketId: "1",
    creator: "0x1234567890abcdef1234567890abcdef12345678",
    question: "Will Bitcoin reach $100,000 by end of 2024?",
    resolutionSpec: {
      source: "CoinGecko API",
      roundingMethod: "nearest",
      failoverSource: "CoinMarketCap API"
    },
    endTime: "1735689600",
    fee: "300",
    isFinalized: false,
    finalAnswer: "0",
    isBlacklisted: false,
    totalVolume: "1500000000000000000000",
    marketFees: "4500000000000000000",
    blockTimestamp: "1704060000",
    transactionHash: "0xmarket1234567890abcdef123456789012345678901234567890abcdef123456789",
    buyOrderIds: [
      {
        orderId: "1",
        maker: "0xabcdef1234567890abcdef1234567890abcdef12",
        marketId: "1",
        orderType: 0,
        answer: 1,
        price: "6500",
        amount: "100000000000000000000",
        filled: "30000000000000000000",
        cancelled: false,
        blockTimestamp: "1704067200",
        transactionHash: "0xabcdef123456789012345678901234567890abcdef123456789012345678901234"
      },
      {
        orderId: "2",
        maker: "0x9876543210fedcba9876543210fedcba98765432",
        marketId: "1",
        orderType: 0,
        answer: 0,
        price: "3500",
        amount: "200000000000000000000",
        filled: "0",
        cancelled: false,
        blockTimestamp: "1704070800",
        transactionHash: "0x123456789abcdef012345678901234567890abcdef012345678901234567890ab"
      }
    ],
    sellOrderIds: [
      {
        orderId: "3",
        maker: "0xfedcba9876543210fedcba9876543210fedcba98",
        marketId: "1",
        orderType: 1,
        answer: 1,
        price: "7500",
        amount: "150000000000000000000",
        filled: "50000000000000000000",
        cancelled: false,
        blockTimestamp: "1704074400",
        transactionHash: "0x987654321fedcba098765432101234567890abcdef012345678901234567890"
      }
    ]
  },
  {
    marketId: "2",
    creator: "0xabcdef1234567890abcdef1234567890abcdef12",
    question: "Will Ethereum implement sharding in Q1 2024?",
    resolutionSpec: {
      source: "Ethereum Foundation Blog",
      roundingMethod: "standard",
      failoverSource: "GitHub ethereum/ethereum-org-website"
    },
    endTime: "1711929600",
    fee: "250",
    isFinalized: true,
    finalAnswer: "0",
    isBlacklisted: false,
    totalVolume: "800000000000000000000",
    marketFees: "2000000000000000000",
    blockTimestamp: "1704063600",
    transactionHash: "0xmarket2234567890abcdef123456789012345678901234567890abcdef123456789",
    buyOrderIds: [],
    sellOrderIds: []
  },
  {
    marketId: "3",
    creator: "0x5678901234567890abcdef1234567890abcdef56",
    question: "Will SpaceX successfully land humans on Mars before 2030?",
    resolutionSpec: {
      source: "NASA.gov official announcement",
      roundingMethod: "standard",
      failoverSource: "SpaceX.com official announcement"
    },
    endTime: "1893456000",
    fee: "200",
    isFinalized: false,
    finalAnswer: "0",
    isBlacklisted: false,
    totalVolume: "5000000000000000000000",
    marketFees: "10000000000000000000",
    blockTimestamp: "1704067200",
    transactionHash: "0xmarket3234567890abcdef123456789012345678901234567890abcdef123456789",
    buyOrderIds: [
      {
        orderId: "4",
        maker: "0x1111222233334444555566667777888899990000",
        marketId: "3",
        orderType: 0,
        answer: 1,
        price: "2500",
        amount: "500000000000000000000",
        filled: "100000000000000000000",
        cancelled: false,
        blockTimestamp: "1704078000",
        transactionHash: "0x1111222233334444555566667777888899990000abcdef123456789012345678"
      }
    ],
    sellOrderIds: [],
    proposal: {
      proposer: "0xaaaa1111bbbb2222cccc3333dddd4444eeee5555",
      answer: "0",
      proposerBondId: "1",
      livenessEnds: "1704067200",
      disputed: true,
      disputer: "0xffff6666eeee7777dddd8888cccc9999bbbb0000",
      disputerBondId: "2"
    },
    isEscalated: true,
    escalationDeadline: "1704153600",
    decision: {
      requestId: "3",
      proposedAnswer: "0",
      voters: ["0x1234567890abcdef1234567890abcdef12345678", "0xabcdef1234567890abcdef1234567890abcdef12"],
      yesVotes: "2",
      noVotes: "1",
      deadline: "1704240000",
      executed: false,
      passed: false
    }
  },
  {
    marketId: "4",
    creator: "0x9999888877776666555544443333222211110000",
    question: "Will the Federal Reserve cut interest rates in January 2024?",
    resolutionSpec: {
      source: "federalreserve.gov FOMC statement",
      roundingMethod: "standard",
      failoverSource: "Bloomberg Terminal"
    },
    endTime: "1706745600",
    fee: "150",
    isFinalized: false,
    finalAnswer: "0",
    isBlacklisted: true,
    totalVolume: "300000000000000000000",
    marketFees: "450000000000000000",
    blockTimestamp: "1704070800",
    transactionHash: "0xmarket4234567890abcdef123456789012345678901234567890abcdef123456789",
    buyOrderIds: [],
    sellOrderIds: [],
    blacklistVote: {
      marketId: "4",
      proposer: "0xcccc3333dddd4444eeee5555ffff6666aaaa1111",
      reason: "Market manipulation detected - coordinated wash trading",
      yesVotes: "5",
      noVotes: "2",
      deadline: "1704326400",
      executed: true
    }
  },
  {
    marketId: "5",
    creator: "0xdddd4444eeee5555ffff6666aaaa1111bbbb2222",
    question: "Will Apple announce a new product category at WWDC 2024?",
    resolutionSpec: {
      source: "Apple.com official WWDC keynote",
      roundingMethod: "up",
      failoverSource: "Apple Newsroom"
    },
    endTime: "1718064000",
    fee: "200",
    isFinalized: false,
    finalAnswer: "0",
    isBlacklisted: false,
    totalVolume: "2500000000000000000000",
    marketFees: "5000000000000000000",
    blockTimestamp: "1704074400",
    transactionHash: "0xmarket5234567890abcdef123456789012345678901234567890abcdef123456789",
    buyOrderIds: [
      {
        orderId: "5",
        maker: "0xeeee5555ffff6666aaaa1111bbbb2222cccc3333",
        marketId: "5",
        orderType: 0,
        answer: 1,
        price: "4000",
        amount: "300000000000000000000",
        filled: "150000000000000000000",
        cancelled: false,
        blockTimestamp: "1704081600",
        transactionHash: "0xeeee5555ffff6666aaaa1111bbbb2222cccc3333abcdef123456789012345678"
      },
      {
        orderId: "6",
        maker: "0xbbbb2222cccc3333dddd4444eeee5555ffff6666",
        marketId: "5",
        orderType: 0,
        answer: 1,
        price: "3800",
        amount: "250000000000000000000",
        filled: "0",
        cancelled: false,
        blockTimestamp: "1704085200",
        transactionHash: "0xbbbb2222cccc3333dddd4444eeee5555ffff6666abcdef123456789012345678"
      }
    ],
    sellOrderIds: [
      {
        orderId: "7",
        maker: "0xaaaa1111bbbb2222cccc3333dddd4444eeee5555",
        marketId: "5",
        orderType: 1,
        answer: 0,
        price: "6200",
        amount: "400000000000000000000",
        filled: "200000000000000000000",
        cancelled: false,
        blockTimestamp: "1704088800",
        transactionHash: "0xaaaa1111bbbb2222cccc3333dddd4444eeee5555abcdef123456789012345678"
      }
    ],
    userBalance: {
      yesShares: "50000000000000000000",
      noShares: "25000000000000000000",
      orderIds: ["6"],
      winnings: "0"
    }
  }
];

export const DUMMY_MARKET: Market = {
  marketId: "1",
  creator: "0x1234567890abcdef1234567890abcdef12345678",
  question: "Will Bitcoin reach $100,000 by end of 2024?",
  resolutionSpec: {
    source: "CoinGecko API",
    roundingMethod: "nearest",
    failoverSource: "CoinMarketCap API"
  },
  endTime: "1735689600",
  fee: "300",
  isFinalized: false,
  finalAnswer: "0",
  isBlacklisted: false,
  totalVolume: "1500000000000000000000",
  marketFees: "4500000000000000000",
  blockTimestamp: "1704060000",
  transactionHash: "0xmarket1234567890abcdef123456789012345678901234567890abcdef123456789",
  buyOrderIds: [
    {
      orderId: "1",
      maker: "0xabcdef1234567890abcdef1234567890abcdef12",
      marketId: "1",
      orderType: 0,
      answer: 1,
      price: "6500",
      amount: "100000000000000000000",
      filled: "30000000000000000000",
      cancelled: false,
      blockTimestamp: "1704067200",
      transactionHash: "0xabcdef123456789012345678901234567890abcdef123456789012345678901234"
    },
    {
      orderId: "2",
      maker: "0x9876543210fedcba9876543210fedcba98765432",
      marketId: "1",
      orderType: 0,
      answer: 0,
      price: "3500",
      amount: "200000000000000000000",
      filled: "0",
      cancelled: false,
      blockTimestamp: "1704070800",
      transactionHash: "0x123456789abcdef012345678901234567890abcdef012345678901234567890ab"
    },
    {
      orderId: "8",
      maker: "0x1111222233334444555566667777888899990000",
      marketId: "1",
      orderType: 0,
      answer: 1,
      price: "6800",
      amount: "75000000000000000000",
      filled: "25000000000000000000",
      cancelled: false,
      blockTimestamp: "1704092400",
      transactionHash: "0x8888888812345678901234567890abcdef123456789012345678901234567890"
    }
  ],
  sellOrderIds: [
    {
      orderId: "3",
      maker: "0xfedcba9876543210fedcba9876543210fedcba98",
      marketId: "1",
      orderType: 1,
      answer: 1,
      price: "7500",
      amount: "150000000000000000000",
      filled: "50000000000000000000",
      cancelled: false,
      blockTimestamp: "1704074400",
      transactionHash: "0x987654321fedcba098765432101234567890abcdef012345678901234567890"
    },
    {
      orderId: "9",
      maker: "0x2222333344445555666677778888999900001111",
      marketId: "1",
      orderType: 1,
      answer: 0,
      price: "6000",
      amount: "120000000000000000000",
      filled: "0",
      cancelled: false,
      blockTimestamp: "1704096000",
      transactionHash: "0x9999999912345678901234567890abcdef123456789012345678901234567890"
    }
  ],
  proposal: {
    proposer: "0xaaaa1111bbbb2222cccc3333dddd4444eeee5555",
    answer: "1",
    proposerBondId: "3",
    livenessEnds: "1735776000",
    disputed: false,
    disputer: "0x0000000000000000000000000000000000000000",
    disputerBondId: "0"
  },
  userBalance: {
    yesShares: "100000000000000000000",
    noShares: "50000000000000000000",
    orderIds: ["1", "9"],
    winnings: "75000000000000000000"
  }
};