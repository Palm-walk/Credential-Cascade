# Credential Cascade

A secure smart contract for managing and transferring encrypted credentials on the Stacks blockchain.

## Overview

Credential Cascade enables users to securely store, manage, and transfer access to critical account credentials and authentication data on-chain. The contract provides a decentralized solution for credential management with built-in access control and ownership transfer capabilities.

## Features

### Core Functionality

- **Credential Storage**: Store encrypted passwords and authentication data for multiple services
- **Access Control**: Grant and revoke access to specific users for each credential
- **Ownership Transfer**: Securely transfer credential ownership to trusted individuals
- **Update Management**: Modify credential data while maintaining audit trails
- **Deletion**: Remove credentials permanently when no longer needed

### Security Features

- Owner-only operations for sensitive actions
- Authorization lists supporting up to 10 users per credential
- Timestamp tracking for creation and modifications
- Encrypted data storage (encryption handled client-side)
- Access validation on all credential operations

## Contract Architecture

### Data Structures

**Credentials Map**
- Stores credential metadata and encrypted data
- Tracks owner, service name, encrypted data, timestamps, and authorized users
- Maximum 500 characters for encrypted data

**User Credentials Map**
- Maintains a list of credential IDs for each user
- Supports up to 50 credentials per user
- Enables quick lookup of user-owned credentials

**Transfer Requests Map**
- Tracks credential transfer requests between users
- Records requester, approval status, and timestamp

### Constants

- `contract-owner`: The deployer of the contract
- Error codes (u100-u106) for various failure scenarios

## Function Reference

### Read-Only Functions

#### get-credential
```clarity
(get-credential (credential-id uint))
```
Retrieves credential details by ID. Returns credential data or none if not found.

#### get-user-credentials
```clarity
(get-user-credentials (user principal))
```
Returns all credential IDs owned by a specific user.

#### is-authorized
```clarity
(is-authorized (credential-id uint) (user principal))
```
Checks if a user is authorized to access a specific credential.

#### get-transfer-request
```clarity
(get-transfer-request (credential-id uint) (recipient principal))
```
Retrieves the status of a credential transfer request.

### Public Functions

#### create-credential
```clarity
(create-credential (service-name (string-ascii 100)) (encrypted-data (string-ascii 500)))
```
Creates a new credential entry. Returns the new credential ID.

**Parameters:**
- `service-name`: Name of the service (max 100 characters)
- `encrypted-data`: Encrypted credential data (max 500 characters)

**Returns:** `(ok uint)` with the new credential ID

#### update-credential
```clarity
(update-credential (credential-id uint) (encrypted-data (string-ascii 500)))
```
Updates existing credential data. Only the owner can perform this action.

**Parameters:**
- `credential-id`: ID of the credential to update
- `encrypted-data`: New encrypted credential data

**Returns:** `(ok true)` on success

#### authorize-user
```clarity
(authorize-user (credential-id uint) (authorized-user principal))
```
Grants access to a credential for another user. Only the owner can authorize users.

**Parameters:**
- `credential-id`: ID of the credential
- `authorized-user`: Principal of the user to authorize

**Returns:** `(ok true)` on success

#### revoke-authorization
```clarity
(revoke-authorization (credential-id uint) (user-to-revoke principal))
```
Removes access from an authorized user. Only the owner can revoke access.

**Parameters:**
- `credential-id`: ID of the credential
- `user-to-revoke`: Principal of the user to revoke

**Returns:** `(ok true)` on success

#### transfer-credential
```clarity
(transfer-credential (credential-id uint) (new-owner principal))
```
Transfers credential ownership to another user. Clears all existing authorizations.

**Parameters:**
- `credential-id`: ID of the credential to transfer
- `new-owner`: Principal of the new owner

**Returns:** `(ok true)` on success

#### delete-credential
```clarity
(delete-credential (credential-id uint))
```
Permanently deletes a credential. Only the owner can delete credentials.

**Parameters:**
- `credential-id`: ID of the credential to delete

**Returns:** `(ok true)` on success

## Error Codes

- `u100`: Owner-only operation attempted by non-owner
- `u101`: Credential not found
- `u102`: Unauthorized access attempt
- `u103`: User already authorized
- `u104`: Invalid recipient for transfer
- `u105`: User credential list full (50 max)
- `u106`: Authorized user list full (10 max)

## Usage Example

### Creating and Managing Credentials

```clarity
;; Create a new credential
(contract-call? .credential-cascade create-credential "GitHub Account" "encrypted-password-data-here")
;; Returns: (ok u1)

;; Authorize another user
(contract-call? .credential-cascade authorize-user u1 'SP2ABC123...)
;; Returns: (ok true)

;; Update credential data
(contract-call? .credential-cascade update-credential u1 "new-encrypted-data")
;; Returns: (ok true)

;; Transfer ownership
(contract-call? .credential-cascade transfer-credential u1 'SP3XYZ789...)
;; Returns: (ok true)

;; Delete credential
(contract-call? .credential-cascade delete-credential u1)
;; Returns: (ok true)
```

## Security Considerations

### Client-Side Encryption Required

**CRITICAL**: This contract stores encrypted data on-chain. You must encrypt credentials client-side before storing them. The contract does not perform encryption or decryption.

**Recommended approach:**
1. Use AES-256 encryption with the user's private key
2. Encrypt credentials in your application before calling `create-credential`
3. Decrypt retrieved credentials client-side using the user's private key
4. Never store unencrypted credentials on-chain

### Access Control

- Only credential owners can update, transfer, or delete credentials
- Authorized users have read-only access to credentials
- Authorization lists are cleared upon ownership transfer
- Maximum of 10 authorized users per credential prevents excessive access sprawl

### Data Limitations

- Service names limited to 100 ASCII characters
- Encrypted data limited to 500 ASCII characters
- Users can manage up to 50 credentials
- Consider these limits when encrypting data

## Deployment

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for deployment
- Understanding of Clarity smart contracts

### Steps

1. Clone the repository
2. Navigate to the contract directory
3. Run tests: `clarinet test`
4. Check contract: `clarinet check`
5. Deploy to testnet: `clarinet deploy --testnet`
6. Deploy to mainnet: `clarinet deploy --mainnet`

## Testing

Run the included test suite:

```bash
clarinet test
```

Tests cover:
- Credential creation and management
- Authorization workflows
- Ownership transfers
- Error conditions
- Access control validation

## Best Practices

### For Users

- Always encrypt credentials before storing
- Use strong encryption algorithms (AES-256 recommended)
- Keep private keys secure
- Regularly update credentials
- Remove authorization for users who no longer need access
- Delete credentials when services are no longer used

### For Developers

- Implement proper client-side encryption
- Handle all error codes appropriately
- Validate user inputs before contract calls
- Implement backup mechanisms for encrypted data
- Provide clear user interfaces for authorization management
- Include warnings about data permanence on blockchain

## Limitations

- No built-in encryption (client-side implementation required)
- Maximum 50 credentials per user
- Maximum 10 authorized users per credential
- 500 character limit for encrypted data
- No built-in key recovery mechanism
- Data is permanent once written to blockchain

## Future Enhancements

Potential improvements for future versions:
- Multi-signature authorization requirements
- Time-limited access grants
- Credential sharing groups
- Emergency access protocols
- Encrypted metadata support
- Integration with decentralized identity systems

## License

MIT License - See LICENSE file for details

## Contributing

Contributions are welcome. Please submit pull requests with:
- Clear description of changes
- Updated tests
- Documentation updates
- Security considerations

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check Clarity language references
- Consult Stacks blockchain documentation

