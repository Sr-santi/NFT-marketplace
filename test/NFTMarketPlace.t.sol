// SPDX-License-Identifier: LGPL-3.0-only
pragma solidity ^0.8.0;

import {Test, console} from "forge-std/Test.sol";
import {NFTMarketPlace} from "../src/NFTMarketPlace.sol";
import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
// import {NFTCollection} from "../src/NFTCollection.sol";

// mock NFT
contract MockNFT is ERC721 {
    constructor() ERC721("MockNFT", "MNFT") {
    }

    function mint(address _to, uint256 _tokenId) public {
        _mint(_to, _tokenId);
    }
}

contract NFTMarketPlaceTest is Test {
    NFTMarketPlace public nftMarketPlace;
    MockNFT public mockNFT;

    address deployer  = vm.addr(1);
    address public user1 = makeAddr("user1");
    address public user2 = makeAddr("user2");
    address public user3 = makeAddr("user3");

    event ListingCreated(address indexed _seller, address indexed _nftAddress, uint256 indexed _tokenId, uint256 _price);
    event ListingCancelled(address indexed _seller, address indexed _address, uint256 indexed _tokenId);
    event NFTSold(address indexed buyer, address indexed seller, address indexed nftAddress, uint256 tokenId, uint256 price);
    event ListingPriceUpdated(address indexed _seller, address indexed _nftAddress, uint256 indexed _tokenId, uint256 _price);

    function setUp() public {
        vm.startPrank(deployer);
        mockNFT = new MockNFT();
        nftMarketPlace = new NFTMarketPlace(deployer);
        vm.stopPrank();

        // mint NFT to owner
        mockNFT.mint(user1, 1);
    }

    function test_mintNFT() public view {
        address NFTOwner = mockNFT.ownerOf(1);
        assertEq(NFTOwner, user1);
    }

    function test_RevertWhen_PriceIsZero_listNFT() public {
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 0 ether;
        vm.expectRevert("Price must be greater that 0");
        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);
        vm.stopPrank();
    }

    function test_RevertWhen_NotOwner_ListNFT() public {
        vm.startPrank(user2);
        uint256 tokenId = 1;
        uint256 price = 1 ether;
        vm.expectRevert("You are not the owner of the NFT");
        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);
        vm.stopPrank();
    }

    function test_UserShouldListNFT() public {
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        vm.expectEmit(true, false, false, false);
        emit IERC721.Approval(user1, address(nftMarketPlace), tokenId);
        mockNFT.approve(address(nftMarketPlace), tokenId);

        vm.expectEmit(true, false, false, false);
        emit ListingCreated(user1, address(mockNFT), tokenId, price);
        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);

        (address _seller, address _nftAddress, uint256 _tokenId, uint256 _price) = nftMarketPlace.listing(address(mockNFT), tokenId);
        assertEq(_seller, user1);
        assertEq(_nftAddress, address(mockNFT));
        assertEq(_tokenId, tokenId);
        assertEq(_price, price);
        vm.stopPrank();
    }

    function test_RevertWhen_UserListNFTTwice() public {
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        vm.expectEmit(true, false, false, false);
        emit IERC721.Approval(user1, address(nftMarketPlace), tokenId);
        mockNFT.approve(address(nftMarketPlace), tokenId);

        vm.expectEmit(true, false, false, false);
        emit ListingCreated(user1, address(mockNFT), tokenId, price);
        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);

        (address _seller, address _nftAddress, uint256 _tokenId, uint256 _price) = nftMarketPlace.listing(address(mockNFT), tokenId);
        assertEq(_seller, user1);
        assertEq(_nftAddress, address(mockNFT));
        assertEq(_tokenId, tokenId);
        assertEq(_price, price);

        uint256 newPrice = 2 ether;
        vm.expectRevert(
            abi.encodeWithSelector(
                NFTMarketPlace.NFTAlreadyListed.selector,
                user1,
                address(mockNFT),
                tokenId
            )
        );
        nftMarketPlace.listNFT(address(mockNFT), tokenId, newPrice);

        vm.stopPrank();
    }

    function test_UserShouldUpdateListingPrice() public {
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        vm.expectEmit(true, false, false, false);
        emit IERC721.Approval(user1, address(nftMarketPlace), tokenId);
        mockNFT.approve(address(nftMarketPlace), tokenId);

        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);

        uint256 newPrice = 2 ether;
        vm.expectEmit(true, false, false, false);
        emit ListingPriceUpdated(user1, address(mockNFT), tokenId, newPrice);
        nftMarketPlace.updateListing(address(mockNFT), tokenId, newPrice);

        vm.stopPrank();
    }

    function test_RevertWhen_NonSellerUpdateListing() public {
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        mockNFT.approve(address(nftMarketPlace), tokenId);

        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);
        vm.stopPrank();

        vm.startPrank(user2);
        uint256 newPrice = 2 ether;
        vm.expectRevert("You are not the seller of this NFT");
        nftMarketPlace.updateListing(address(mockNFT), tokenId, newPrice);

        vm.stopPrank();
    }

    function test_UserShouldCancelListing() public {
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        mockNFT.approve(address(nftMarketPlace), tokenId);

        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);

        // cancel listing
        vm.expectEmit(true, false, false, false);
        emit ListingCancelled(user1, address(mockNFT), tokenId);
        nftMarketPlace.cancelListing(address(mockNFT), tokenId);

        (address _seller, , , ) = nftMarketPlace.listing(address(mockNFT), tokenId);
        assertEq(_seller, address(0));

        vm.stopPrank();
    }

    function test_RevertWhen_NonSellerCancelListing() public {
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        mockNFT.approve(address(nftMarketPlace), tokenId);

        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);
        vm.stopPrank();

        vm.startPrank(user2);
        vm.expectRevert("You are not the seller of this NFT");
        nftMarketPlace.cancelListing(address(mockNFT), tokenId);
        vm.stopPrank();
    }

    function test_RevertWhen_BuyNFT_NoApproval() public {
        // 1. User1 lists the NFT (without approving the marketplace)
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        vm.expectEmit(true, false, false, false);
        emit IERC721.Approval(user1, address(nftMarketPlace), tokenId);
        mockNFT.approve(address(nftMarketPlace), tokenId);

        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);

        // revoke approval
        mockNFT.approve(address(0), tokenId);
        vm.stopPrank();

        // 2. User2 tries to buy it
        vm.startPrank(user2);
        vm.deal(user2, 2 ether); // give user2 some money.
        
        vm.expectRevert(
            abi.encodeWithSelector(
                NFTMarketPlace.NFTNotApprovedForMarketplace.selector,
                address(mockNFT),
                tokenId
            )
        );
        nftMarketPlace.buyNFT{value: price}(address(mockNFT), tokenId);
        
        vm.stopPrank();
    }

    function test_RevertWhen_BuyNFT_SellerNotOwner() public {
        // 1. User1 lists the NFT (without approving the marketplace)
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        vm.expectEmit(true, false, false, false);
        emit IERC721.Approval(user1, address(nftMarketPlace), tokenId);
        mockNFT.approve(address(nftMarketPlace), tokenId);

        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);

        // Transfer the NFT to user3
        mockNFT.transferFrom(user1, user3, tokenId);
        vm.stopPrank();

        // 2. User2 tries to buy it
        vm.startPrank(user2);
        vm.deal(user2, 2 ether); // give user2 some money.
        
        vm.expectRevert(
            abi.encodeWithSelector(
                NFTMarketPlace.NFTNotOwnedBySeller.selector,
                address(mockNFT),
                tokenId
            )
        );
        nftMarketPlace.buyNFT{value: price}(address(mockNFT), tokenId);
        
        vm.stopPrank();
    }

    function test_RevertWhen_BuyNFT_PriceNotCorrect() public {
        // 1. User1 lists the NFT (without approving the marketplace)
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        vm.expectEmit(true, false, false, false);
        emit IERC721.Approval(user1, address(nftMarketPlace), tokenId);
        mockNFT.approve(address(nftMarketPlace), tokenId);

        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);
        vm.stopPrank();

        // 2. User2 tries to buy it
        vm.startPrank(user2);
        vm.deal(user2, 2 ether); // give user2 some money.
        
        vm.expectRevert("Price is not correct");
        nftMarketPlace.buyNFT{value: 2 ether}(address(mockNFT), tokenId);
        
        vm.stopPrank();
    }

    function test_UserShouldBuyNFT() public {
        // 1. User1 lists the NFT (without approving the marketplace)
        vm.startPrank(user1);
        uint256 tokenId = 1;
        uint256 price = 1 ether;

        // approve the marketplace to transfer the NFT
        vm.expectEmit(true, false, false, false);
        emit IERC721.Approval(user1, address(nftMarketPlace), tokenId);
        mockNFT.approve(address(nftMarketPlace), tokenId);

        nftMarketPlace.listNFT(address(mockNFT), tokenId, price);
        vm.stopPrank();

        // 2. User2 tries to buy it
        vm.startPrank(user2);
        vm.deal(user2, 2 ether); // give user2 some money.
        
        vm.expectEmit(true, false, false, false);
        emit NFTSold(user2, user1, address(mockNFT), tokenId, price);
        nftMarketPlace.buyNFT{value: price}(address(mockNFT), tokenId);

        // validate buyer ownership 
        assertEq(mockNFT.ownerOf(tokenId), user2);
        vm.stopPrank();

        // validate that funds are transferred to the seller
        assertEq(address(user1).balance, price);

        // VERIFY: Approval is cleared
        assertEq(mockNFT.getApproved(tokenId), address(0));
    }
}