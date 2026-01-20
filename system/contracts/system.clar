;; BitIdentity - Decentralized Identity and Reputation System on Stacks
;; A Bitcoin-native identity protocol with on-chain reputation scoring

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-attestation (err u104))
(define-constant err-self-attestation (err u105))
(define-constant err-invalid-score (err u106))

;; Data Variables
(define-data-var platform-fee uint u0)
(define-data-var min-reputation-score uint u0)

;; Data Maps
(define-map identities
  principal
  {
    username: (string-ascii 50),
    bio: (string-utf8 280),
    created-at: uint,
    reputation-score: uint,
    attestation-count: uint,
    verified: bool
  }
)

(define-map attestations
  { from: principal, to: principal }
  {
    attestation-type: (string-ascii 50),
    message: (string-utf8 280),
    score: uint,
    created-at: uint,
    revoked: bool
  }
)

(define-map credentials
  { owner: principal, credential-id: uint }
  {
    credential-type: (string-ascii 50),
    issuer: principal,
    data-hash: (buff 32),
    issued-at: uint,
    expires-at: (optional uint),
    revoked: bool
  }
)

(define-map credential-counter principal uint)

;; Public Functions

;; Create a new identity
(define-public (create-identity (username (string-ascii 50)) (bio (string-utf8 280)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? identities caller)) err-already-exists)
    (ok (map-set identities caller {
      username: username,
      bio: bio,
      created-at: block-height,
      reputation-score: u50,
      attestation-count: u0,
      verified: false
    }))
  )
)

;; Update identity profile
(define-public (update-profile (username (string-ascii 50)) (bio (string-utf8 280)))
  (let
    (
      (caller tx-sender)
      (identity (unwrap! (map-get? identities caller) err-not-found))
    )
    (ok (map-set identities caller (merge identity {
      username: username,
      bio: bio
    })))
  )
)

;; Attest to another user's identity or reputation
(define-public (create-attestation 
    (to principal) 
    (attestation-type (string-ascii 50))
    (message (string-utf8 280))
    (score uint))
  (let
    (
      (caller tx-sender)
      (from-identity (unwrap! (map-get? identities caller) err-not-found))
      (to-identity (unwrap! (map-get? identities to) err-not-found))
    )
    (asserts! (not (is-eq caller to)) err-self-attestation)
    (asserts! (and (>= score u1) (<= score u100)) err-invalid-score)
    
    ;; Create attestation
    (map-set attestations { from: caller, to: to } {
      attestation-type: attestation-type,
      message: message,
      score: score,
      created-at: block-height,
      revoked: false
    })
    
    ;; Update recipient's reputation
    (map-set identities to (merge to-identity {
      reputation-score: (+ (get reputation-score to-identity) score),
      attestation-count: (+ (get attestation-count to-identity) u1)
    }))
    
    (ok true)
  )
)

;; Revoke an attestation
(define-public (revoke-attestation (to principal))
  (let
    (
      (caller tx-sender)
      (attestation (unwrap! (map-get? attestations { from: caller, to: to }) err-not-found))
      (to-identity (unwrap! (map-get? identities to) err-not-found))
    )
    (asserts! (not (get revoked attestation)) err-invalid-attestation)
    
    ;; Mark attestation as revoked
    (map-set attestations { from: caller, to: to } (merge attestation {
      revoked: true
    }))
    
    ;; Update recipient's reputation (subtract the score)
    (map-set identities to (merge to-identity {
      reputation-score: (if (>= (get reputation-score to-identity) (get score attestation))
                           (- (get reputation-score to-identity) (get score attestation))
                           u0),
      attestation-count: (if (> (get attestation-count to-identity) u0)
                            (- (get attestation-count to-identity) u1)
                            u0)
    }))
    
    (ok true)
  )
)

;; Issue a verifiable credential
(define-public (issue-credential
    (to principal)
    (credential-type (string-ascii 50))
    (data-hash (buff 32))
    (expires-at (optional uint)))
  (let
    (
      (caller tx-sender)
      (counter (default-to u0 (map-get? credential-counter to)))
      (new-counter (+ counter u1))
    )
    (asserts! (is-some (map-get? identities caller)) err-not-found)
    (asserts! (is-some (map-get? identities to)) err-not-found)
    
    (map-set credentials { owner: to, credential-id: new-counter } {
      credential-type: credential-type,
      issuer: caller,
      data-hash: data-hash,
      issued-at: block-height,
      expires-at: expires-at,
      revoked: false
    })
    
    (map-set credential-counter to new-counter)
    (ok new-counter)
  )
)

;; Revoke a credential (only issuer can revoke)
(define-public (revoke-credential (owner principal) (credential-id uint))
  (let
    (
      (caller tx-sender)
      (credential (unwrap! (map-get? credentials { owner: owner, credential-id: credential-id }) err-not-found))
    )
    (asserts! (is-eq caller (get issuer credential)) err-unauthorized)
    (asserts! (not (get revoked credential)) err-invalid-attestation)
    
    (ok (map-set credentials { owner: owner, credential-id: credential-id } (merge credential {
      revoked: true
    })))
  )
)

;; Verify identity (owner only for now, could be extended to trusted verifiers)
(define-public (verify-identity (user principal))
  (let
    (
      (identity (unwrap! (map-get? identities user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set identities user (merge identity {
      verified: true
    })))
  )
)

;; Read-only functions

(define-read-only (get-identity (user principal))
  (map-get? identities user)
)

(define-read-only (get-attestation (from principal) (to principal))
  (map-get? attestations { from: from, to: to })
)

(define-read-only (get-credential (owner principal) (credential-id uint))
  (map-get? credentials { owner: owner, credential-id: credential-id })
)

(define-read-only (get-credential-count (owner principal))
  (default-to u0 (map-get? credential-counter owner))
)

(define-read-only (get-reputation-score (user principal))
  (match (map-get? identities user)
    identity (ok (get reputation-score identity))
    err-not-found
  )
)

(define-read-only (is-verified (user principal))
  (match (map-get? identities user)
    identity (ok (get verified identity))
    err-not-found
  )
)