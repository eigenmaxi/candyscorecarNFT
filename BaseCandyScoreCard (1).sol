// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";
import "@openzeppelin/contracts/utils/Base64.sol";

contract BaseCandyScorecard is ERC721, Ownable {
    using Strings for uint256;

    uint256 private _tokenIdCounter;
    
    struct Scorecard {
        uint256 score;
        string playerName;
        uint256 rank;
        uint256 timestamp;
        string compliment;
    }
    
    mapping(uint256 => Scorecard) public scorecards;
    mapping(address => uint256[]) public playerTokens;
    
    event ScorecardMinted(
        address indexed player,
        uint256 indexed tokenId,
        uint256 score,
        string playerName,
        uint256 rank
    );

    constructor() ERC721("Base Candy Scorecard", "BASECANDY") Ownable(msg.sender) {
        _tokenIdCounter = 1; // Start from 1
    }

    /**
     * @dev Mint a scorecard NFT (free mint)
     * @param score Player's game score
     * @param playerName Player's name
     * @param rank Player's leaderboard rank
     * @param compliment Game compliment message
     */
    function mintScorecard(
        uint256 score,
        string memory playerName,
        uint256 rank,
        string memory compliment
    ) public returns (uint256) {
        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;
        
        _safeMint(msg.sender, tokenId);
        
        scorecards[tokenId] = Scorecard({
            score: score,
            playerName: playerName,
            rank: rank,
            timestamp: block.timestamp,
            compliment: compliment
        });
        
        playerTokens[msg.sender].push(tokenId);
        
        emit ScorecardMinted(msg.sender, tokenId, score, playerName, rank);
        
        return tokenId;
    }

    /**
     * @dev Get all token IDs owned by a player
     */
    function getPlayerTokens(address player) public view returns (uint256[] memory) {
        return playerTokens[player];
    }

    /**
     * @dev Get scorecard details
     */
    function getScorecard(uint256 tokenId) public view returns (Scorecard memory) {
        require(_ownerOf(tokenId) != address(0), "Token does not exist");
        return scorecards[tokenId];
    }

    /**
     * @dev Get total supply
     */
    function totalSupply() public view returns (uint256) {
        return _tokenIdCounter - 1;
    }

    /**
     * @dev Generate trophy emoji based on rank
     */
    function getTrophyEmoji(uint256 rank) internal pure returns (string memory) {
        if (rank == 1) return unicode"🏆";
        if (rank <= 3) return unicode"🥇";
        if (rank <= 10) return unicode"🥈";
        if (rank <= 50) return unicode"🥉";
        return unicode"🍬";
    }

    /**
     * @dev Generate SVG image for the scorecard
     */
    function generateSVG(uint256 tokenId) internal view returns (string memory) {
        Scorecard memory card = scorecards[tokenId];
        string memory trophy = getTrophyEmoji(card.rank);
        
        return string(
            abi.encodePacked(
                '<svg width="500" height="700" xmlns="http://www.w3.org/2000/svg">',
                '<defs>',
                '<linearGradient id="bg" x1="0%" y1="0%" x2="0%" y2="100%">',
                '<stop offset="0%" style="stop-color:#001133;stop-opacity:1" />',
                '<stop offset="100%" style="stop-color:#0033aa;stop-opacity:1" />',
                '</linearGradient>',
                '</defs>',
                '<rect width="500" height="700" fill="url(#bg)"/>',
                '<text x="250" y="80" font-family="Arial" font-size="48" fill="#00d4ff" text-anchor="middle" font-weight="bold">Base Candy</text>',
                '<text x="250" y="130" font-family="Arial" font-size="24" fill="#ffffff" text-anchor="middle">',
                trophy,
                '</text>',
                '<rect x="50" y="180" width="400" height="400" rx="20" fill="rgba(255,255,255,0.1)" stroke="#00d4ff" stroke-width="2"/>',
                '<text x="250" y="240" font-family="Arial" font-size="20" fill="#ffffff" text-anchor="middle" font-weight="bold">PLAYER</text>',
                '<text x="250" y="280" font-family="Arial" font-size="28" fill="#00d4ff" text-anchor="middle" font-weight="bold">',
                card.playerName,
                '</text>',
                '<text x="250" y="340" font-family="Arial" font-size="18" fill="#ffffff" text-anchor="middle">SCORE</text>',
                '<text x="250" y="390" font-family="Arial" font-size="56" fill="#00d4ff" text-anchor="middle" font-weight="bold">',
                card.score.toString(),
                '</text>',
                '<text x="250" y="450" font-family="Arial" font-size="18" fill="#ffffff" text-anchor="middle">RANK</text>',
                '<text x="250" y="490" font-family="Arial" font-size="36" fill="#ffd700" text-anchor="middle" font-weight="bold">#',
                card.rank.toString(),
                '</text>',
                '<text x="250" y="540" font-family="Arial" font-size="16" fill="#ffffff" text-anchor="middle" opacity="0.8">',
                card.compliment,
                '</text>',
                '<text x="250" y="640" font-family="Arial" font-size="14" fill="#ffffff" text-anchor="middle" opacity="0.6">Base Candy Scorecard NFT</text>',
                '<text x="250" y="665" font-family="Arial" font-size="12" fill="#ffffff" text-anchor="middle" opacity="0.5">Token #',
                tokenId.toString(),
                '</text>',
                '</svg>'
            )
        );
    }

    /**
     * @dev Generate metadata JSON
     */
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(_ownerOf(tokenId) != address(0), "Token does not exist");
        
        Scorecard memory card = scorecards[tokenId];
        string memory svg = generateSVG(tokenId);
        
        string memory json = Base64.encode(
            bytes(
                string(
                    abi.encodePacked(
                        '{"name":"Base Candy Scorecard #',
                        tokenId.toString(),
                        '","description":"Base Candy game scorecard for ',
                        card.playerName,
                        ' with a score of ',
                        card.score.toString(),
                        ' and rank #',
                        card.rank.toString(),
                        '","image":"data:image/svg+xml;base64,',
                        Base64.encode(bytes(svg)),
                        '","attributes":[',
                        '{"trait_type":"Score","value":',
                        card.score.toString(),
                        '},',
                        '{"trait_type":"Rank","value":',
                        card.rank.toString(),
                        '},',
                        '{"trait_type":"Player","value":"',
                        card.playerName,
                        '"},',
                        '{"trait_type":"Compliment","value":"',
                        card.compliment,
                        '"}',
                        ']}'
                    )
                )
            )
        );
        
        return string(abi.encodePacked("data:application/json;base64,", json));
    }
}