// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";
import "@openzeppelin/contracts/utils/Base64.sol";

contract BaseCandyScoreCard is ERC721, Ownable {
    using Strings for uint256;

    struct ScoreCard {
        string playerName;
        uint256 score;
        uint256 rank;
        string compliment;
        uint256 timestamp;
    }

    uint256 private _tokenIdCounter;
    mapping(uint256 => ScoreCard) public scoreCards;
    mapping(address => uint256[]) public playerTokens;

    event ScoreCardMinted(
        address indexed player,
        uint256 indexed tokenId,
        string playerName,
        uint256 score,
        uint256 rank
    );

    constructor() ERC721("Base Candy Score Card", "BCSC") Ownable(msg.sender) {
        _tokenIdCounter = 1;
    }

    /**
     * @dev Mint a new score card NFT (Free mint - user only pays gas)
     * @param playerName Name of the player
     * @param score Game score
     * @param rank Leaderboard rank
     * @param compliment Achievement compliment
     */
    function mintScoreCard(
        string memory playerName,
        uint256 score,
        uint256 rank,
        string memory compliment
    ) external returns (uint256) {
        require(bytes(playerName).length > 0, "Name cannot be empty");
        require(bytes(playerName).length <= 32, "Name too long");
        require(score > 0, "Score must be greater than 0");

        uint256 tokenId = _tokenIdCounter;
        _tokenIdCounter++;

        _safeMint(msg.sender, tokenId);

        scoreCards[tokenId] = ScoreCard({
            playerName: playerName,
            score: score,
            rank: rank,
            compliment: compliment,
            timestamp: block.timestamp
        });

        playerTokens[msg.sender].push(tokenId);

        emit ScoreCardMinted(msg.sender, tokenId, playerName, score, rank);

        return tokenId;
    }

    /**
     * @dev Get all token IDs owned by a player
     */
    function getPlayerTokens(address player) external view returns (uint256[] memory) {
        return playerTokens[player];
    }

    /**
     * @dev Get trophy emoji based on rank
     */
    function getTrophyEmoji(uint256 rank) internal pure returns (string memory) {
        if (rank == 1) return "&#x1F3C6;"; // 🏆 Trophy
        if (rank <= 3) return "&#x1F947;"; // 🥇 Gold medal
        if (rank <= 10) return "&#x1F948;"; // 🥈 Silver medal
        if (rank <= 25) return "&#x1F949;"; // 🥉 Bronze medal
        if (rank <= 50) return "&#x2B50;"; // ⭐ Star
        return "&#x1F36C;"; // 🍬 Candy
    }

    /**
     * @dev Generate SVG for score card
     */
    function generateSVG(uint256 tokenId) internal view returns (string memory) {
        ScoreCard memory card = scoreCards[tokenId];
        string memory trophy = getTrophyEmoji(card.rank);

        return string(
            abi.encodePacked(
                '<svg width="500" height="700" xmlns="http://www.w3.org/2000/svg">',
                '<defs>',
                '<linearGradient id="grad" x1="0%" y1="0%" x2="0%" y2="100%">',
                '<stop offset="0%" style="stop-color:#001133;stop-opacity:1" />',
                '<stop offset="100%" style="stop-color:#0033aa;stop-opacity:1" />',
                '</linearGradient>',
                '</defs>',
                '<rect width="500" height="700" fill="url(#grad)"/>',
                '<rect x="20" y="20" width="460" height="660" rx="20" fill="rgba(255,255,255,0.1)" stroke="#00d4ff" stroke-width="3"/>',
                '<text x="250" y="80" font-family="Arial, sans-serif" font-size="32" font-weight="bold" fill="#00d4ff" text-anchor="middle">BASE CANDY</text>',
                '<text x="250" y="120" font-family="Arial, sans-serif" font-size="20" fill="#ffffff" text-anchor="middle">Score Card</text>',
                '<text x="250" y="200" font-family="Arial, sans-serif" font-size="60" text-anchor="middle">',trophy,'</text>',
                '<text x="250" y="280" font-family="Arial, sans-serif" font-size="28" font-weight="bold" fill="#ffffff" text-anchor="middle">',card.playerName,'</text>',
                '<rect x="100" y="320" width="300" height="2" fill="#00d4ff"/>',
                '<text x="250" y="380" font-family="Arial, sans-serif" font-size="24" fill="#e8f6ff" text-anchor="middle">Score</text>',
                '<text x="250" y="430" font-family="Arial, sans-serif" font-size="48" font-weight="bold" fill="#00d4ff" text-anchor="middle">',card.score.toString(),'</text>',
                '<text x="250" y="490" font-family="Arial, sans-serif" font-size="24" fill="#e8f6ff" text-anchor="middle">Rank #',card.rank.toString(),'</text>',
                '<text x="250" y="560" font-family="Arial, sans-serif" font-size="18" fill="#ffd166" text-anchor="middle" style="font-style:italic">',card.compliment,'</text>',
                '<text x="250" y="640" font-family="Arial, sans-serif" font-size="14" fill="rgba(255,255,255,0.6)" text-anchor="middle">Token ID: #',tokenId.toString(),'</text>',
                '</svg>'
            )
        );
    }

    /**
     * @dev Generate token URI with on-chain metadata
     */
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(ownerOf(tokenId) != address(0), "Token does not exist");

        ScoreCard memory card = scoreCards[tokenId];
        string memory svg = generateSVG(tokenId);
        string memory svgBase64 = Base64.encode(bytes(svg));

        string memory json = string(
            abi.encodePacked(
                '{"name": "Base Candy Score Card #',
                tokenId.toString(),
                '", "description": "',
                card.playerName,
                ' achieved a score of ',
                card.score.toString(),
                ' and ranked #',
                card.rank.toString(),
                ' on the Base Candy leaderboard!", "image": "data:image/svg+xml;base64,',
                svgBase64,
                '", "attributes": [',
                '{"trait_type": "Player", "value": "',
                card.playerName,
                '"},',
                '{"trait_type": "Score", "value": ',
                card.score.toString(),
                '},',
                '{"trait_type": "Rank", "value": ',
                card.rank.toString(),
                '},',
                '{"trait_type": "Compliment", "value": "',
                card.compliment,
                '"},',
                '{"trait_type": "Timestamp", "value": ',
                card.timestamp.toString(),
                '}',
                ']}'
            )
        );

        return string(abi.encodePacked("data:application/json;base64,", Base64.encode(bytes(json))));
    }

    /**
     * @dev Get total number of minted tokens
     */
    function totalSupply() external view returns (uint256) {
        return _tokenIdCounter - 1;
    }
}