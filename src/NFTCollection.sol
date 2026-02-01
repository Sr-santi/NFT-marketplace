// SPDX-License-Identifier: LGPL-3.0-only
pragma solidity ^0.8.0;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
// import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

// Notes
// TODO: stablish a fee for minting
// Note: I decided to use the default tokenURI function from ERC721
contract NFTCollection is ERC721URIStorage {
    using Strings for uint256;

    uint256 public currentTokenId;
    uint256 public totalSupply;
    string public baseURI;

    event Mint(address _userAddress, uint256 _tokenId);

    constructor(string memory _name, string memory _symbol, uint256 _totalSupply, string memory _initialBaseURI) ERC721(_name, _symbol) {
        baseURI = _initialBaseURI;
        totalSupply = _totalSupply;
    }

    function mint() public {
        require(currentTokenId < totalSupply, "NFTCollection: Total supply reached");
        uint256 _tokenId = currentTokenId;
        _safeMint(msg.sender, _tokenId);
        currentTokenId++;
        emit Mint(msg.sender, _tokenId);
    }

    function _baseURI() internal view override returns (string memory) {
        return baseURI;
    }
}