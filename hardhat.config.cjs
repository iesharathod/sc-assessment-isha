require("@nomiclabs/hardhat-web3");
require("@nomiclabs/hardhat-truffle5");

/** @type {import("hardhat/config").HardhatUserConfig} */
module.exports = {
  solidity: {
    compilers: [
      { version: "0.7.0" },
      { version: "0.8.20" }
    ]
  },
  networks: {
    hardhat: {
      chainId: 5777,
      gas: 8000000
    },
    test: {
      url: "http://127.0.0.1:8545",
      gas: 8000000,
      chainId: 5777
    }
  },
  paths: {
    sources: "contracts",
    tests: "test",
    cache: "cache",
    artifacts: "artifacts"
  }
};