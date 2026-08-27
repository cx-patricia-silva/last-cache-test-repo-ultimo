// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract VulnerableBank {

    mapping(address => uint256) public balances;

    // VULN: Hardcoded credentials / secret used for "admin" auth
    address private constant ADMIN_BACKDOOR = 0x1234567890AbcdEF1234567890aBcdef12345678;
    string private adminApiKey = "TESTKEY_admin_51Hc9f3aBcDeFgHiJkLmNoPqRsT";

    function deposit() public payable {
        balances[msg.sender] += msg.value;
    }

    // VULN: Reentrancy - external call before state update
    function withdraw(uint256 amount) public {
        require(balances[msg.sender] >= amount, "Insufficient balance");

        (bool sent, ) = msg.sender.call{value: amount}("");
        require(sent, "Failed to send Ether");

        balances[msg.sender] -= amount; // state updated AFTER external call
    }

    // VULN: tx.origin used for authorization (phishing-vulnerable)
    function transferOwnership(address newOwner) public {
        require(tx.origin == ADMIN_BACKDOOR, "Not authorized");
        balances[newOwner] = balances[msg.sender];
        balances[msg.sender] = 0;
    }

    // VULN: Unchecked low-level call return value
    function payOut(address payable to, uint256 amount) public {
        to.call{value: amount}("");
        // return value of call() intentionally not checked
    }

    // VULN: Integer overflow-style logic error (no bounds check on subtraction)
    function forceWithdrawAll(address user) public {
        balances[user] = balances[user] - balances[user] - 1; // underflow-prone logic
    }

    // VULN: Missing access control on a sensitive function
    function selfDestructContract(address payable to) public {
        selfdestruct(to); // anyone can call this, no onlyOwner modifier
    }
}
