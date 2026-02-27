// SPDX-License-Identifier: MIT
pragma solidity ^0.8.3;

contract MultiSig {

    error NotOwner();
    error TxDoesNotExist();
    error AlreadyExecuted();
    error AlreadyApproved();
    error NotEnoughApprovals();
    error OwnerLessThanZero();

    event Deposit(address indexed snder, uint amount, uint balance);
    event Submit(uint indexed txId);
    event Approve(address indexed owner, uint indexed txId);
    event Execute(uint indexed txId);
    event Revoke(address indexed owner, uint indexed txId);

    address[] public owners;
    mapping(address => bool) public isOwner;
    uint public required;

    struct Transaction {
        address to;
        uint value;
        bytes data;
        bool executed;
        uint numApprovals;
    }

    Transaction[] public transactions;
    mapping(uint => mapping(address => bool)) public approved;

    modifier onlyOwner() {
        if(!isOwner[msg.sender])
            revert NotOwner();
         _;

    }

    modifier txExists(uint _txId) {
        if(transactions.length < _txId) 
            revert TxDoesNotExist();
        _;
    }

    modifier notExecuted(uint _txId) {
        //require(!transactions[_txId].executed, "Already executed");
        if(transactions[_txId].executed)
            revert AlreadyExecuted();
        _;
    }

    modifier notApproved   ( uint _txId) {
        //require(!approved[_txId][msg.sender], "Already approved");
        if(approved[_txId][msg.sender])
            revert AlreadyApproved();
        _;
    }

    constructor(address[] memory _owners, uint _required) {
        //require(_owners.length > 0, "Owners required");
        if(_owners.length < 0) revert OwnerLessThanZero();
        require(
            _required > 0 && _required <= _owners.length,
            "Invalid required number"
        );

        for(uint i = 0; i < _owners.length; i++) {
            address owner = _owners[i];

            require(owner != address(0), "Invalid owner");
            require(!isOwner[owner], "Owner not unique");

            isOwner[owner] = true;
            owners.push(owner);
        }

        required = _required;
    }

    receive() external payable {
        emit Deposit(msg.sender, msg.value, address(this).balance);
    }

    function submit(address _to, uint _value, bytes memory _data ) public onlyOwner {
        transactions.push(
            Transaction({
                to: _to,
                value: _value,
                data: _data,
                executed: false,
                numApprovals: 0
            })
        );

        emit Submit(transactions.length - 1);
    }

   function approve(uint _txId)
        public
        onlyOwner
        txExists(_txId)
        notExecuted(_txId)
        notApproved(_txId)
    {
        Transaction storage transaction = transactions[_txId];

        transaction.numApprovals += 1;
        approved[_txId][msg.sender] = true;

        emit Approve(msg.sender, _txId);
    }
    function execute(uint _txId)
        public
        onlyOwner
        txExists(_txId)
        notExecuted(_txId)
    {
        Transaction storage transaction = transactions[_txId];

        require(transaction.numApprovals >= required, "Not enough approvals");

        transaction.executed = true;

        (bool success, ) = transaction.to.call{value: transaction.value} (transaction.data);
        require(success, "Tx failed");

        emit Execute(_txId);
    }

    function revoke(uint _txId) public onlyOwner txExists(_txId) notExecuted(_txId) {
        require(approved[_txId][msg.sender], "Not approved");

        Transaction storage transaction = transactions[_txId];

        transaction.numApprovals -= 1;
        approved[_txId][msg.sender] = false;

        emit Revoke(msg.sender, _txId);
    }

}

/*

function arraySum(uint[] memory arr) public pure returns (uint) {
    uint total = 0;
    for (uint i = 0; i < arr.length; i++) {
        total += arr[i];
    }
    return total;
}

*/