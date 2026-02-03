// SPDX-License-Identifier: LGPL-3.0-only
pragma solidity ^0.8.0;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

// TODO: add fees for marketplace
// TODO: add a getListing function to get listing and remove it from marketplace if permission in not granted
// make listing and internal variable
contract NFTMarketPlace is Ownable, ReentrancyGuard {

    struct Listing {
        address seller;
        address nftAddress;
        uint256 tokenId;
        uint256 price;
    }

    mapping(address nftAddress => mapping(uint256 tokenId => Listing)) public listing;

    event ListingCreated(address indexed _seller, address indexed _nftAddress, uint256 indexed _tokenId, uint256 _price);
    event ListingCancelled(address indexed _seller, address indexed _address, uint256 indexed _tokenId);
    event NFTSold(address indexed buyer, address indexed seller, address indexed nftAddress, uint256 tokenId, uint256 price);
    event ListingPriceUpdated(address indexed _seller, address indexed _nftAddress, uint256 indexed _tokenId, uint256 _price);
    

    modifier onlySeller(address _nftAdress, uint256 _tokenId) {
        Listing memory _listing = listing[_nftAdress][_tokenId];
        require(_listing.seller == msg.sender, "You are not the seller of this NFT");
        _;
    }

    error NFTNotOwnedBySeller(address _nftAddress, uint256 _tokenId);
    error NFTAlreadyListed(address _seller, address _nftAddress, uint256 _tokenId);
    error ListingPriceNotChanged(address _seller, address _nftAddress, uint256 _tokenId, uint256 _price);
    error NFTNotApprovedForMarketplace(address _nftAddress, uint256 _tokenId);

    modifier NFTisListed(address _nftAddress, uint256 _tokenId) {
        require(listing[_nftAddress][_tokenId].seller != address(0), "NFT is not listed");
        _;
    }

    constructor(address _owner) Ownable(_owner) { }

    function listNFT(address _nftAddress, uint256 _tokenId, uint256 _price) external  nonReentrant {
        require(_price > 0, "Price must be greater that 0");
        IERC721 nft = IERC721(_nftAddress);
        address owner = nft.ownerOf(_tokenId);
        require(owner == msg.sender, "You are not the owner of the NFT");

        // check if the NFT is approved for the marketplace
        bool isApproved = nft.getApproved(_tokenId) == address(this) || nft.isApprovedForAll(owner, address(this));
        require(isApproved, "Marketplace is not approved to transfer this NFT");

        // check if the NFT is already listed
        Listing memory existingListing = listing[_nftAddress][_tokenId];
        if (existingListing.seller == msg.sender) {
            revert NFTAlreadyListed(msg.sender, _nftAddress, _tokenId);
        }
        
        Listing memory _listing = Listing({
            seller: msg.sender,
            nftAddress: _nftAddress,
            tokenId: _tokenId,
            price: _price
        });

        listing[_nftAddress][_tokenId] = _listing;
        emit ListingCreated(msg.sender, _nftAddress, _tokenId, _price);
    }

    function updateListing(address _nftAddress, uint256 _tokenId, uint256 _price) external nonReentrant onlySeller(_nftAddress, _tokenId) {
        Listing memory existingListing = listing[_nftAddress][_tokenId];

        if (existingListing.price == _price) {
            revert ListingPriceNotChanged(msg.sender, _nftAddress, _tokenId, _price);
        }
        
        Listing memory newListing = Listing({
            seller: existingListing.seller,
            nftAddress: existingListing.nftAddress,
            tokenId: existingListing.tokenId,
            price: _price
        });

        listing[_nftAddress][_tokenId] = newListing;
        emit ListingPriceUpdated(msg.sender, _nftAddress, _tokenId, _price);
    }

    // TODO: user should revoke the approval after canceling the listing
    function cancelListing(address _nftAddress, uint256 _tokenId) external nonReentrant onlySeller(_nftAddress, _tokenId) {
        _removeListing(_nftAddress, _tokenId);
    }

    function _removeListing(address _nftAddress, uint256 _tokenId) internal {
        delete listing[_nftAddress][_tokenId];
        emit ListingCancelled(msg.sender, _nftAddress, _tokenId);
    }

    // TODO: we can modify this to accept custom tokens or stablecoins
    function buyNFT(address _nftAddress, uint256 _tokenId) payable external nonReentrant NFTisListed(_nftAddress, _tokenId) {
        Listing memory _listing = listing[_nftAddress][_tokenId];
        require(msg.value == _listing.price, "Price is not correct");

        // Recheck the NFT is still owned by seller
        IERC721 nft = IERC721(_nftAddress);
        bool isOwner = nft.ownerOf(_tokenId) == _listing.seller;
        bool isApproved = nft.getApproved(_tokenId) == address(this) || nft.isApprovedForAll(_listing.seller, address(this));
        if (!isOwner) {
            revert NFTNotOwnedBySeller(_nftAddress, _tokenId);
        }

        if (!isApproved) {
            revert NFTNotApprovedForMarketplace(_nftAddress, _tokenId);
        }

        _removeListing(_nftAddress, _tokenId);     
        IERC721(_nftAddress).safeTransferFrom(address(_listing.seller), msg.sender, _tokenId);

        (bool sent, ) = _listing.seller.call{value: msg.value}("");
        require(sent, "Fail");
        emit NFTSold(msg.sender, _listing.seller, _nftAddress, _tokenId, msg.value);
    }
}