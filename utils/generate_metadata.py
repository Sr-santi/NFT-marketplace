import json
import os
import re

def generate_metadata(count, output_dir="metadata", base_image_url="ipfs://YOUR_CID_HERE"):
    """
    Generates JSON metadata files for NFTs, appending to existing ones.
    """
    
    # Create the output directory if it doesn't exist
    if not os.path.exists(output_dir):
        os.makedirs(output_dir)

    # 1. Find the highest existing ID
    existing_files = os.listdir(output_dir)
    max_id = -1
    for filename in existing_files:
        # Match files like "0.json", "15.json"
        match = re.match(r"^(\d+)$", filename)
        if match:
            file_id = int(match.group(1))
            if file_id > max_id:
                max_id = file_id

    start_id = max_id + 1
    end_id = start_id + count

    print(f"Found existing files up to ID {max_id}. Generating {count} new files starting from ID {start_id}...")

    # 2. Loop from the new start_id
    for i in range(start_id, end_id):
        # customized metadata structure
        metadata = {
            "name": f"NFT #{i}",
            "description": f"This is the authentic metadata for NFT #{i}",
            "image": f"{base_image_url}/{i}.png",
            "attributes": [
                {
                    "trait_type": "Rarity",
                    "value": "Common" if i % 2 == 0 else "Rare"
                },
                {
                    "trait_type": "Level",
                    "value": (i % 10) + 1
                }
            ]
        }
        
        # Save as individual JSON files no extension
        filename = os.path.join(output_dir, f"{i}")
        with open(filename, "w") as f:
            json.dump(metadata, f, indent=4)
            
    print(f"Successfully generated files {start_id}.json to {end_id - 1}.json in '{output_dir}/'")

if __name__ == "__main__":
    # Configuration
    NFT_COUNT_TO_ADD = 1
    # Replace this with your actual image folder CID
    BASE_IMAGE_URI = "ipfs://bafybeiguoayvm6ruw6fg443be4aceuxrhk7obxmqzjbodycaqjn6g7hnpy" 
    
    generate_metadata(NFT_COUNT_TO_ADD, output_dir="uris", base_image_url=BASE_IMAGE_URI)