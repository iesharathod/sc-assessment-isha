// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract Token is ERC20 {
    // =============================================================
    //                     OPTIMIZED HOLDER TRACKING
    // =============================================================
    address[] private _holders;
    mapping(address => uint256) private _holderIndex; // index + 1 (0 = not in list)

    // =============================================================
    //                     DIVIDENDS
    // =============================================================
    mapping(address => uint256) public dividendsOwed;

    event DividendsDistributed(uint256 amount);
    event DividendClaimed(address indexed holder, uint256 amount);

    constructor() ERC20("Test token", "TEST") {}

    // =============================================================
    //                     MINT (TEST-COMPATIBLE)
    // =============================================================
    function mint() public payable {
        require(msg.value > 0, "No ETH");
        _addHolder(msg.sender);
        _mint(msg.sender, msg.value);
    }

    // =============================================================
    //                     BURN (TEST-COMPATIBLE)
    // =============================================================
    function burn(address to) public {
        uint256 amount = balanceOf(msg.sender);
        require(amount > 0, "No balance");
        _burn(msg.sender, amount);
        _removeHolderIfZero(msg.sender);
        payable(to).transfer(amount);
    }

    // =============================================================
    //                     DEPOSIT / WITHDRAW
    // =============================================================
    function deposit() external payable {
        mint();
    }

    function withdraw(uint256 amount) external {
        require(balanceOf(msg.sender) >= amount, "Insufficient balance");
        _burn(msg.sender, amount);
        _removeHolderIfZero(msg.sender);
        payable(msg.sender).transfer(amount);
    }

    // =============================================================
    //                     DIVIDEND DISTRIBUTION
    // =============================================================
    function recordDividend() external payable {
        require(msg.value > 0, "No ETH");
        require(totalSupply() > 0, "No supply");

        uint256 total = totalSupply();
        uint256 remaining = msg.value;

        for (uint256 i = 0; i < _holders.length; ++i) {
            address holder = _holders[i];
            uint256 bal = balanceOf(holder);
            if (bal == 0) continue;

            uint256 share = (bal * msg.value) / total;
            dividendsOwed[holder] += share;
            remaining -= share;
        }

        if (remaining > 0) {
            payable(msg.sender).transfer(remaining);
        }

        emit DividendsDistributed(msg.value);
    }

    // =============================================================
    //                     CLAIM DIVIDENDS — withdrawDividend FIRST
    // =============================================================
    function withdrawDividend(address to) public {
        uint256 owed = dividendsOwed[msg.sender];
        require(owed > 0, "No dividend");

        dividendsOwed[msg.sender] = 0;
        payable(to).transfer(owed);

        emit DividendClaimed(msg.sender, owed);
    }

    function claimDividends() external {
        withdrawDividend(msg.sender);
    }

    // =============================================================
    //                     VIEW HELPERS
    // =============================================================
    function getWithdrawableDividend(address account) external view returns (uint256) {
        return dividendsOwed[account];
    }

    // =============================================================
    //                     ERC20 HOOK — AUTO-TRACK HOLDERS
    // =============================================================
    function _update(
        address from,
        address to,
        uint256 value
    ) internal override {
        super._update(from, to, value);
        
        if (from == address(0)) {
            _addHolder(to);
        } else if (to == address(0)) {
            _removeHolderIfZero(from);
        } else {
            _addHolder(to);
            _removeHolderIfZero(from);
        }
    }

    // =============================================================
    //                     HOLDER MANAGEMENT (O(1) ADD/REMOVE)
    // =============================================================
    function _addHolder(address account) private {
        if (balanceOf(account) == 0 || _holderIndex[account] != 0) return;

        _holders.push(account);
        _holderIndex[account] = _holders.length; // index + 1
    }

    function _removeHolderIfZero(address account) private {
        if (balanceOf(account) > 0 || _holderIndex[account] == 0) return;

        uint256 index = _holderIndex[account] - 1;
        address last = _holders[_holders.length - 1];

        _holders[index] = last;
        _holderIndex[last] = index + 1;

        _holders.pop();
        delete _holderIndex[account];
    }

    // =============================================================
    //                     VIEW HELPERS (FOR TESTS)
    // =============================================================
    function getNumTokenHolders() external view returns (uint256) {
        return _holders.length;
    }

    function getTokenHolder(uint256 index) external view returns (address) {
        require(index > 0 && index <= _holders.length, "Invalid index");
        return _holders[index - 1];
    }

    function holdersCount() external view returns (uint256) {
        return _holders.length;
    }

    function isHolder(address account) external view returns (bool) {
        return _holderIndex[account] != 0;
    }
}