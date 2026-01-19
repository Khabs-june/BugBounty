;; title: BugBounty
;; version: 1.0.0
;; summary: ERC-20 style token for bug bounty rewards
;; description: Issues fungible tokens based on whitehat hacker contributions,
;;              tracking the on-chain impact of security disclosures.

;; traits
;; Implements SIP-010 fungible token standard

;; token definitions
(define-fungible-token bug-bounty-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-DISCLOSURE-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-REWARDED (err u104))
(define-constant ERR-INVALID-SEVERITY (err u105))
(define-constant ERR-DISCLOSURE-EXISTS (err u106))

;; Severity levels and their token rewards
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)

(define-constant REWARD-LOW u100)
(define-constant REWARD-MEDIUM u500)
(define-constant REWARD-HIGH u2000)
(define-constant REWARD-CRITICAL u10000)

;; data vars
(define-data-var token-name (string-ascii 32) "BugBounty Token")
(define-data-var token-symbol (string-ascii 10) "BBT")
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var token-decimals uint u6)
(define-data-var disclosure-nonce uint u0)
(define-data-var total-disclosures uint u0)
(define-data-var total-rewards-issued uint u0)

;; data maps
;; Track security disclosures
(define-map disclosures
    { disclosure-id: uint }
    {
        reporter: principal,
        severity: uint,
        description-hash: (buff 32),
        timestamp: uint,
        rewarded: bool,
        reward-amount: uint
    }
)

;; Track total contributions per hacker
(define-map hacker-stats
    { hacker: principal }
    {
        total-disclosures: uint,
        total-rewards: uint,
        critical-count: uint,
        high-count: uint,
        medium-count: uint,
        low-count: uint
    }
)

;; Authorized validators who can approve disclosures
(define-map validators
    { validator: principal }
    { active: bool }
)

;; public functions

;; SIP-010 transfer function
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? bug-bounty-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; Add a validator (owner only)
(define-public (add-validator (validator principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (ok (map-set validators { validator: validator } { active: true }))
    )
)

;; Remove a validator (owner only)
(define-public (remove-validator (validator principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (ok (map-set validators { validator: validator } { active: false }))
    )
)

;; Submit a security disclosure
(define-public (submit-disclosure (description-hash (buff 32)) (severity uint))
    (let
        (
            (disclosure-id (var-get disclosure-nonce))
        )
        (asserts! (and (>= severity SEVERITY-LOW) (<= severity SEVERITY-CRITICAL)) ERR-INVALID-SEVERITY)
        (map-set disclosures
            { disclosure-id: disclosure-id }
            {
                reporter: tx-sender,
                severity: severity,
                description-hash: description-hash,
                timestamp: stacks-block-height,
                rewarded: false,
                reward-amount: u0
            }
        )
        (var-set disclosure-nonce (+ disclosure-id u1))
        (var-set total-disclosures (+ (var-get total-disclosures) u1))
        (ok disclosure-id)
    )
)

;; Approve and reward a disclosure (validator only)
(define-public (approve-and-reward (disclosure-id uint))
    (let
        (
            (disclosure (unwrap! (map-get? disclosures { disclosure-id: disclosure-id }) ERR-DISCLOSURE-NOT-FOUND))
            (reporter (get reporter disclosure))
            (severity (get severity disclosure))
            (reward-amount (calculate-reward severity))
            (current-stats (default-to
                { total-disclosures: u0, total-rewards: u0, critical-count: u0, high-count: u0, medium-count: u0, low-count: u0 }
                (map-get? hacker-stats { hacker: reporter })
            ))
        )
        (asserts! (is-validator tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get rewarded disclosure)) ERR-ALREADY-REWARDED)

        ;; Mint reward tokens to reporter
        (try! (ft-mint? bug-bounty-token reward-amount reporter))

        ;; Update disclosure status
        (map-set disclosures
            { disclosure-id: disclosure-id }
            (merge disclosure { rewarded: true, reward-amount: reward-amount })
        )

        ;; Update hacker stats
        (map-set hacker-stats
            { hacker: reporter }
            {
                total-disclosures: (+ (get total-disclosures current-stats) u1),
                total-rewards: (+ (get total-rewards current-stats) reward-amount),
                critical-count: (if (is-eq severity SEVERITY-CRITICAL)
                    (+ (get critical-count current-stats) u1)
                    (get critical-count current-stats)),
                high-count: (if (is-eq severity SEVERITY-HIGH)
                    (+ (get high-count current-stats) u1)
                    (get high-count current-stats)),
                medium-count: (if (is-eq severity SEVERITY-MEDIUM)
                    (+ (get medium-count current-stats) u1)
                    (get medium-count current-stats)),
                low-count: (if (is-eq severity SEVERITY-LOW)
                    (+ (get low-count current-stats) u1)
                    (get low-count current-stats))
            }
        )

        ;; Update total rewards issued
        (var-set total-rewards-issued (+ (var-get total-rewards-issued) reward-amount))

        (ok reward-amount)
    )
)

;; Owner can mint tokens for special rewards
(define-public (mint-bonus (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-mint? bug-bounty-token amount recipient))
        (var-set total-rewards-issued (+ (var-get total-rewards-issued) amount))
        (ok true)
    )
)

;; Set token URI (owner only)
(define-public (set-token-uri (new-uri (optional (string-utf8 256))))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (ok (var-set token-uri new-uri))
    )
)

;; read only functions

;; SIP-010 functions
(define-read-only (get-name)
    (ok (var-get token-name))
)

(define-read-only (get-symbol)
    (ok (var-get token-symbol))
)

(define-read-only (get-decimals)
    (ok (var-get token-decimals))
)

(define-read-only (get-balance (account principal))
    (ok (ft-get-balance bug-bounty-token account))
)

(define-read-only (get-total-supply)
    (ok (ft-get-supply bug-bounty-token))
)

(define-read-only (get-token-uri)
    (ok (var-get token-uri))
)

;; Get disclosure details
(define-read-only (get-disclosure (disclosure-id uint))
    (map-get? disclosures { disclosure-id: disclosure-id })
)

;; Get hacker statistics
(define-read-only (get-hacker-stats (hacker principal))
    (map-get? hacker-stats { hacker: hacker })
)

;; Check if address is a validator
(define-read-only (is-validator (address principal))
    (or
        (is-eq address CONTRACT-OWNER)
        (default-to false (get active (map-get? validators { validator: address })))
    )
)

;; Get total disclosures count
(define-read-only (get-total-disclosures)
    (ok (var-get total-disclosures))
)

;; Get total rewards issued
(define-read-only (get-total-rewards-issued)
    (ok (var-get total-rewards-issued))
)

;; Get current disclosure nonce
(define-read-only (get-disclosure-nonce)
    (ok (var-get disclosure-nonce))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok CONTRACT-OWNER)
)

;; private functions

;; Calculate reward based on severity
(define-private (calculate-reward (severity uint))
    (if (is-eq severity SEVERITY-CRITICAL)
        REWARD-CRITICAL
        (if (is-eq severity SEVERITY-HIGH)
            REWARD-HIGH
            (if (is-eq severity SEVERITY-MEDIUM)
                REWARD-MEDIUM
                REWARD-LOW
            )
        )
    )
)
