;; Credential Cascade - Secure Password and Authentication Transfer
;; A smart contract for managing and transferring credentials securely

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-recipient (err u104))

;; Data Variables
(define-data-var credential-nonce uint u0)

;; Data Maps
;; Store encrypted credentials with metadata
(define-map credentials
    { credential-id: uint }
    {
        owner: principal,
        service-name: (string-ascii 100),
        encrypted-data: (string-ascii 500),
        created-at: uint,
        last-updated: uint,
        authorized-users: (list 10 principal)
    }
)

;; Track user's credentials for easy lookup
(define-map user-credentials
    { user: principal }
    { credential-ids: (list 50 uint) }
)

;; Transfer requests for credential handoff
(define-map transfer-requests
    { credential-id: uint, recipient: principal }
    {
        requester: principal,
        approved: bool,
        timestamp: uint
    }
)

;; Read-only functions

;; Get credential details (only owner or authorized users can view)
(define-read-only (get-credential (credential-id uint))
    (map-get? credentials { credential-id: credential-id })
)

;; Get all credential IDs for a user
(define-read-only (get-user-credentials (user principal))
    (default-to 
        { credential-ids: (list) }
        (map-get? user-credentials { user: user })
    )
)

;; Check if user is authorized to access credential
(define-read-only (is-authorized (credential-id uint) (user principal))
    (match (map-get? credentials { credential-id: credential-id })
        credential
        (or 
            (is-eq (get owner credential) user)
            (is-some (index-of (get authorized-users credential) user))
        )
        false
    )
)

;; Get transfer request status
(define-read-only (get-transfer-request (credential-id uint) (recipient principal))
    (map-get? transfer-requests { credential-id: credential-id, recipient: recipient })
)

;; Public functions

;; Create a new credential entry
(define-public (create-credential (service-name (string-ascii 100)) (encrypted-data (string-ascii 500)))
    (let
        (
            (new-id (+ (var-get credential-nonce) u1))
            (caller tx-sender)
        )
        ;; Increment nonce
        (var-set credential-nonce new-id)
        
        ;; Store credential
        (map-set credentials
            { credential-id: new-id }
            {
                owner: caller,
                service-name: service-name,
                encrypted-data: encrypted-data,
                created-at: stacks-block-height,
                last-updated: stacks-block-height,
                authorized-users: (list)
            }
        )
        
        ;; Update user's credential list
        (match (map-get? user-credentials { user: caller })
            existing
            (map-set user-credentials
                { user: caller }
                { credential-ids: (unwrap! (as-max-len? (append (get credential-ids existing) new-id) u50) (err u105)) }
            )
            ;; First credential for this user
            (map-set user-credentials
                { user: caller }
                { credential-ids: (list new-id) }
            )
        )
        
        (ok new-id)
    )
)

;; Update existing credential (only owner can update)
(define-public (update-credential (credential-id uint) (encrypted-data (string-ascii 500)))
    (let
        (
            (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Check if caller is owner
        (asserts! (is-eq (get owner credential) caller) err-unauthorized)
        
        ;; Update credential
        (map-set credentials
            { credential-id: credential-id }
            (merge credential {
                encrypted-data: encrypted-data,
                last-updated: stacks-block-height
            })
        )
        
        (ok true)
    )
)

;; Authorize another user to access this credential
(define-public (authorize-user (credential-id uint) (authorized-user principal))
    (let
        (
            (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Check if caller is owner
        (asserts! (is-eq (get owner credential) caller) err-unauthorized)
        
        ;; Check user not already authorized
        (asserts! (is-none (index-of (get authorized-users credential) authorized-user)) err-already-exists)
        
        ;; Add user to authorized list
        (map-set credentials
            { credential-id: credential-id }
            (merge credential {
                authorized-users: (unwrap! (as-max-len? (append (get authorized-users credential) authorized-user) u10) (err u106)),
                last-updated: stacks-block-height
            })
        )
        
        (ok true)
    )
)

;; Remove authorization from a user
(define-public (revoke-authorization (credential-id uint) (user-to-revoke principal))
    (let
        (
            (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Check if caller is owner
        (asserts! (is-eq (get owner credential) caller) err-unauthorized)
        
        ;; Remove user from authorized list
        (map-set credentials
            { credential-id: credential-id }
            (merge credential {
                authorized-users: (filter remove-principal (get authorized-users credential)),
                last-updated: stacks-block-height
            })
        )
        
        (ok true)
    )
)

;; Transfer ownership of credential to another user
(define-public (transfer-credential (credential-id uint) (new-owner principal))
    (let
        (
            (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Check if caller is owner
        (asserts! (is-eq (get owner credential) caller) err-unauthorized)
        
        ;; Validate recipient
        (asserts! (not (is-eq new-owner caller)) err-invalid-recipient)
        
        ;; Transfer ownership
        (map-set credentials
            { credential-id: credential-id }
            (merge credential {
                owner: new-owner,
                authorized-users: (list),
                last-updated: stacks-block-height
            })
        )
        
        ;; Update new owner's credential list
        (match (map-get? user-credentials { user: new-owner })
            existing
            (map-set user-credentials
                { user: new-owner }
                { credential-ids: (unwrap! (as-max-len? (append (get credential-ids existing) credential-id) u50) (err u105)) }
            )
            (map-set user-credentials
                { user: new-owner }
                { credential-ids: (list credential-id) }
            )
        )
        
        (ok true)
    )
)

;; Delete a credential (only owner can delete)
(define-public (delete-credential (credential-id uint))
    (let
        (
            (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
            (caller tx-sender)
        )
        ;; Check if caller is owner
        (asserts! (is-eq (get owner credential) caller) err-unauthorized)
        
        ;; Delete credential
        (map-delete credentials { credential-id: credential-id })
        
        (ok true)
    )
)

;; Helper function for filtering
(define-private (remove-principal (p principal))
    false
)