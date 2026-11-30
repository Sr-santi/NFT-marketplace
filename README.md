# NFT Marketplace

A fixed-price NFT marketplace and an ERC-721 collection in Solidity, built with Foundry and OpenZeppelin.

## Contracts

**`src/NFTMarketPlace.sol`**: list, reprice, cancel and buy any ERC-721.

- `listNFT(nft, tokenId, price)`: the owner lists a token after approving the marketplace.
- `updateListing` / `cancelListing`: seller only.
- `buyNFT(nft, tokenId)`: pay the exact price in ETH; the marketplace re-checks ownership and approval, transfers the token and pays the seller.
- `ReentrancyGuard` on every state change; custom errors for double listing, unchanged price, lost ownership or approval.

**`src/NFTCollection.sol`**: an `ERC721URIStorage` collection with a fixed supply and an IPFS base URI; anyone can `mint()` the next token until supply runs out.

Deployed on Arbitrum One: [`0x5ac06b9e2165c7bf2646544ab9e3326710a27c2c`](https://arbiscan.io/address/0x5ac06b9e2165c7bf2646544ab9e3326710a27c2c) (collection, supply 2).

## Build and test

Needs [Foundry](https://book.getfoundry.sh/).

```sh
git clone --recurse-submodules https://github.com/Sr-santi/NFT-marketplace.git
cd NFT-marketplace
forge test
```

13 tests cover listing, repricing, cancelling and buying, including each revert path.

## Deploy a collection

```sh
PRIVATE_KEY=<key> forge script script/DeployNFTCollection.s.sol --rpc-url <rpc_url> --broadcast
```

`utils/generate_metadata.py` writes the JSON metadata files for the collection's tokens.

## Next

- Marketplace fees.
- Payment in ERC-20 tokens or stablecoins.
