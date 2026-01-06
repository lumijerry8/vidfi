
VidFi is a blockchain-based video streaming rewards system built on Stacks that enables direct compensation for content creators. This platform eliminates intermediaries and allows viewers to reward creators instantly through STX micropayments while tracking engagement metrics on-chain.

## Overview

VidFi creates a transparent ecosystem where creators upload video content metadata, viewers stream and interact with content, and rewards flow directly from viewers to creators. The smart contract manages creator profiles, video metadata, streaming sessions, and automated reward distribution based on watch time and engagement.

## Core Features

### Creator Management
- Register as a verified content creator with profile information
- Upload video content with metadata (title, description, duration, category)
- Track total earnings and video statistics
- Manage content library with multiple videos per creator
- Update creator profiles and video information

### Viewer Rewards System
- Stream videos with on-chain session tracking
- Reward creators based on watch duration
- Rate and review video content
- Build watch history and engagement records
- Automatic reward calculation based on watch percentage

### Platform Mechanics
- Configurable platform fee percentage for sustainability
- Minimum watch time requirements for reward eligibility
- Video category system for content organization
- View count and rating aggregation
- Streaming session verification and tracking

## Technical Architecture

### Data Structures

**Creators Map**: Stores creator profiles including wallet address, username, bio, total earnings, video count, and registration timestamp.

**Videos Map**: Contains video metadata including creator reference, title, description, duration, view count, rating average, category, upload timestamp, and active status.

**Streaming Sessions Map**: Tracks individual viewing sessions with viewer address, video reference, watch duration, reward amount, session timestamp, and completion status.

**Viewer Ratings Map**: Records viewer feedback with rating scores and optional review text.

### Key Functions

- `register-creator`: Onboard new content creators to the platform
- `upload-video`: Add new video content with complete metadata
- `start-streaming-session`: Initialize a viewing session for tracking
- `complete-streaming-session`: Finalize session and process rewards
- `rate-video`: Submit viewer ratings and reviews
- `claim-creator-earnings`: Withdraw accumulated rewards
- `update-video-info`: Modify video metadata
- `deactivate-video`: Remove content from active listings

## Configuration

- Platform Fee: 5% of all transactions
- Minimum Watch Time: 30 seconds for reward eligibility
- Supported Categories: Tutorial, Entertainment, Educational, Music, Gaming, Lifestyle, Technology, Finance

## Usage

### For Creators
1. Register as a creator with `register-creator`
2. Upload videos using `upload-video` with metadata
3. Viewers stream content and send rewards automatically
4. Claim earnings periodically with `claim-creator-earnings`

### For Viewers
1. Browse available videos using read-only functions
2. Start streaming session with `start-streaming-session`
3. Complete session with `complete-streaming-session` to reward creator
4. Rate videos with `rate-video` to provide feedback

## Smart Contract Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- No external dependencies or cross-contract calls
- Transparent reward distribution logic
- Immutable session and rating records

## Development

This project uses Clarinet for Clarity smart contract development.

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## License

MIT License
