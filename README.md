BioDAO is a decentralized autonomous organization (DAO) designed to fund open medical research projects. The platform enables researchers to submit proposals for funding, allows community members to vote on proposals, and automatically distributes funds to approved research projects.

## Features

### Core Functionality
- **Proposal Submission**: Researchers can submit detailed research proposals with funding requirements
- **Community Voting**: DAO members can vote on submitted proposals using their governance tokens
- **Automated Fund Distribution**: Approved proposals receive funding automatically based on voting outcomes
- **Transparent Governance**: All voting and funding decisions are recorded on-chain for transparency

### Key Components
- **Governance Token**: Members receive voting power proportional to their token holdings
- **Proposal Management**: Create, review, and manage research funding proposals
- **Voting Mechanism**: Democratic voting system with configurable quorum requirements
- **Treasury Management**: Secure handling of DAO funds and automated distributions

## Smart Contract Architecture

### Main Contract: `biodao-core`
The core contract implements the complete DAO functionality including:
- Proposal creation and management
- Voting mechanisms and tallying
- Fund distribution logic
- Member registration and token management
- Administrative functions

## Usage

### For Researchers
1. Submit a research proposal with detailed information and funding requirements
2. Wait for the voting period to complete
3. If approved, receive funding automatically to your designated address

### For DAO Members
1. Join the DAO by obtaining governance tokens
2. Review active proposals and their details
3. Cast votes on proposals you wish to support or oppose
4. Participate in governance decisions

### For Administrators
1. Manage DAO parameters such as voting periods and quorum requirements
2. Handle emergency situations or administrative tasks
3. Monitor treasury and funding distributions

## Development

### Prerequisites
- [Clarinet CLI](https://docs.hiro.so/clarinet)
- Node.js and npm

### Setup
```bash
# Clone and navigate to project
cd biodao

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Project Structure
```
biodao/
├── contracts/          # Smart contracts (.clar files)
├── tests/             # Test files
├── settings/          # Network configurations
├── docs/              # Documentation
├── Clarinet.toml      # Project configuration
└── package.json       # Node.js dependencies
```

## Contract Details

### Data Structures
- **Proposals**: Store research project details, funding amounts, and voting status
- **Members**: Track DAO membership and voting power
- **Votes**: Record individual voting decisions
- **Treasury**: Manage DAO funds and distributions

### Key Functions
- `submit-proposal`: Submit new research funding proposal
- `vote-on-proposal`: Cast vote on active proposal
- `execute-proposal`: Execute approved proposal and distribute funds
- `join-dao`: Become a DAO member
- `get-proposal-details`: Retrieve proposal information

## Security Considerations

- All financial transactions are validated and logged
- Voting periods prevent manipulation and ensure fair participation
- Multi-signature requirements for administrative functions
- Access controls prevent unauthorized actions

## License

This project is licensed under the MIT License.

## Contributing

We welcome contributions from the community. Please submit pull requests with detailed descriptions of changes and ensure all tests pass.

## Contact

For questions or support, please open an issue in the project repository.