;; title: DevScore
;; version: 1.0.0
;; summary: Developer reputation oracle for smart contract creators
;; description: Tracks deployment history, security audits passed, and bug bounty responses
;;              with multi-layered verification system for developer reputation scoring.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DEVELOPER-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-REGISTERED (err u102))
(define-constant ERR-INVALID-SCORE (err u103))
(define-constant ERR-AUDIT-NOT-FOUND (err u104))
(define-constant ERR-DEPLOYMENT-NOT-FOUND (err u105))
(define-constant ERR-BOUNTY-NOT-FOUND (err u106))
(define-constant ERR-INVALID-VERIFIER (err u107))
(define-constant ERR-ALREADY-VERIFIED (err u108))

;; Roles
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ROLE-ADMIN u1)
(define-constant ROLE-VERIFIER u2)

;; Scoring weights
(define-constant DEPLOYMENT-WEIGHT u10)
(define-constant AUDIT-WEIGHT u50)
(define-constant BOUNTY-RESPONSE-WEIGHT u30)

;; data vars
;;

(define-data-var next-deployment-id uint u1)
(define-data-var next-audit-id uint u1)
(define-data-var next-bounty-id uint u1)

;; data maps
;;

;; Developer profile
(define-map developers
    principal
    {
        registered-at: uint,
        total-deployments: uint,
        total-audits-passed: uint,
        total-bounties-resolved: uint,
        reputation-score: uint,
        is-active: bool
    }
)

;; Deployment records
(define-map deployments
    uint
    {
        developer: principal,
        contract-id: (string-ascii 256),
        deployed-at: uint,
        network: (string-ascii 20),
        is-verified: bool,
        verifier: (optional principal)
    }
)

;; Developer deployments index
(define-map developer-deployments
    { developer: principal, deployment-index: uint }
    uint
)

;; Security audit records
(define-map security-audits
    uint
    {
        developer: principal,
        contract-id: (string-ascii 256),
        auditor: (string-ascii 100),
        audit-date: uint,
        passed: bool,
        severity-issues-found: uint,
        is-verified: bool,
        verifier: (optional principal)
    }
)

;; Developer audits index
(define-map developer-audits
    { developer: principal, audit-index: uint }
    uint
)

;; Bug bounty responses
(define-map bug-bounty-responses
    uint
    {
        developer: principal,
        bounty-platform: (string-ascii 100),
        response-time-hours: uint,
        severity: (string-ascii 20),
        resolved: bool,
        resolution-date: uint,
        is-verified: bool,
        verifier: (optional principal)
    }
)

;; Developer bounties index
(define-map developer-bounties
    { developer: principal, bounty-index: uint }
    uint
)

;; Authorized verifiers
(define-map verifiers
    principal
    {
        authorized-by: principal,
        authorized-at: uint,
        role: uint,
        is-active: bool
    }
)

;; Admins
(define-map admins
    principal
    bool
)

;; public functions
;;

;; Initialize contract owner as admin
(map-set admins CONTRACT-OWNER true)

;; Register a new developer
(define-public (register-developer)
    (let
        (
            (developer tx-sender)
        )
        (asserts! (is-none (map-get? developers developer)) ERR-ALREADY-REGISTERED)
        (ok (map-set developers developer
            {
                registered-at: stacks-block-height,
                total-deployments: u0,
                total-audits-passed: u0,
                total-bounties-resolved: u0,
                reputation-score: u0,
                is-active: true
            }
        ))
    )
)

;; Add a deployment record
(define-public (add-deployment (contract-id (string-ascii 256)) (network (string-ascii 20)))
    (let
        (
            (developer tx-sender)
            (deployment-id (var-get next-deployment-id))
            (dev-profile (unwrap! (map-get? developers developer) ERR-DEVELOPER-NOT-FOUND))
            (deployment-count (get total-deployments dev-profile))
        )
        ;; Create deployment record
        (map-set deployments deployment-id
            {
                developer: developer,
                contract-id: contract-id,
                deployed-at: stacks-block-height,
                network: network,
                is-verified: false,
                verifier: none
            }
        )
        ;; Index deployment for developer
        (map-set developer-deployments
            { developer: developer, deployment-index: deployment-count }
            deployment-id
        )
        ;; Update developer profile
        (map-set developers developer
            (merge dev-profile { total-deployments: (+ deployment-count u1) })
        )
        ;; Increment deployment ID
        (var-set next-deployment-id (+ deployment-id u1))
        ;; Recalculate reputation score
        (try! (update-reputation-score developer))
        (ok deployment-id)
    )
)

;; Add a security audit record
(define-public (add-security-audit
    (contract-id (string-ascii 256))
    (auditor (string-ascii 100))
    (passed bool)
    (severity-issues uint)
)
    (let
        (
            (developer tx-sender)
            (audit-id (var-get next-audit-id))
            (dev-profile (unwrap! (map-get? developers developer) ERR-DEVELOPER-NOT-FOUND))
            (audit-count (get total-audits-passed dev-profile))
        )
        ;; Create audit record
        (map-set security-audits audit-id
            {
                developer: developer,
                contract-id: contract-id,
                auditor: auditor,
                audit-date: stacks-block-height,
                passed: passed,
                severity-issues-found: severity-issues,
                is-verified: false,
                verifier: none
            }
        )
        ;; Index audit for developer
        (map-set developer-audits
            { developer: developer, audit-index: audit-count }
            audit-id
        )
        ;; Update developer profile if audit passed
        (if passed
            (map-set developers developer
                (merge dev-profile { total-audits-passed: (+ audit-count u1) })
            )
            true
        )
        ;; Increment audit ID
        (var-set next-audit-id (+ audit-id u1))
        ;; Recalculate reputation score
        (try! (update-reputation-score developer))
        (ok audit-id)
    )
)

;; Add a bug bounty response record
(define-public (add-bounty-response
    (bounty-platform (string-ascii 100))
    (response-time-hours uint)
    (severity (string-ascii 20))
    (resolved bool)
)
    (let
        (
            (developer tx-sender)
            (bounty-id (var-get next-bounty-id))
            (dev-profile (unwrap! (map-get? developers developer) ERR-DEVELOPER-NOT-FOUND))
            (bounty-count (get total-bounties-resolved dev-profile))
        )
        ;; Create bounty record
        (map-set bug-bounty-responses bounty-id
            {
                developer: developer,
                bounty-platform: bounty-platform,
                response-time-hours: response-time-hours,
                severity: severity,
                resolved: resolved,
                resolution-date: stacks-block-height,
                is-verified: false,
                verifier: none
            }
        )
        ;; Index bounty for developer
        (map-set developer-bounties
            { developer: developer, bounty-index: bounty-count }
            bounty-id
        )
        ;; Update developer profile if bounty resolved
        (if resolved
            (map-set developers developer
                (merge dev-profile { total-bounties-resolved: (+ bounty-count u1) })
            )
            true
        )
        ;; Increment bounty ID
        (var-set next-bounty-id (+ bounty-id u1))
        ;; Recalculate reputation score
        (try! (update-reputation-score developer))
        (ok bounty-id)
    )
)

;; Verify a deployment (verifiers only)
(define-public (verify-deployment (deployment-id uint))
    (let
        (
            (verifier tx-sender)
            (deployment (unwrap! (map-get? deployments deployment-id) ERR-DEPLOYMENT-NOT-FOUND))
        )
        (asserts! (is-authorized-verifier verifier) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-verified deployment)) ERR-ALREADY-VERIFIED)
        (map-set deployments deployment-id
            (merge deployment { is-verified: true, verifier: (some verifier) })
        )
        (ok true)
    )
)

;; Verify a security audit (verifiers only)
(define-public (verify-audit (audit-id uint))
    (let
        (
            (verifier tx-sender)
            (audit (unwrap! (map-get? security-audits audit-id) ERR-AUDIT-NOT-FOUND))
        )
        (asserts! (is-authorized-verifier verifier) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-verified audit)) ERR-ALREADY-VERIFIED)
        (map-set security-audits audit-id
            (merge audit { is-verified: true, verifier: (some verifier) })
        )
        (ok true)
    )
)

;; Verify a bug bounty response (verifiers only)
(define-public (verify-bounty (bounty-id uint))
    (let
        (
            (verifier tx-sender)
            (bounty (unwrap! (map-get? bug-bounty-responses bounty-id) ERR-BOUNTY-NOT-FOUND))
        )
        (asserts! (is-authorized-verifier verifier) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-verified bounty)) ERR-ALREADY-VERIFIED)
        (map-set bug-bounty-responses bounty-id
            (merge bounty { is-verified: true, verifier: (some verifier) })
        )
        (ok true)
    )
)

;; Add a verifier (admins only)
(define-public (add-verifier (verifier principal) (role uint))
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (ok (map-set verifiers verifier
            {
                authorized-by: tx-sender,
                authorized-at: stacks-block-height,
                role: role,
                is-active: true
            }
        ))
    )
)

;; Remove a verifier (admins only)
(define-public (remove-verifier (verifier principal))
    (let
        (
            (verifier-data (unwrap! (map-get? verifiers verifier) ERR-INVALID-VERIFIER))
        )
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (ok (map-set verifiers verifier
            (merge verifier-data { is-active: false })
        ))
    )
)

;; Update reputation score (internal)
(define-public (update-reputation-score (developer principal))
    (let
        (
            (dev-profile (unwrap! (map-get? developers developer) ERR-DEVELOPER-NOT-FOUND))
            (deployment-score (* (get total-deployments dev-profile) DEPLOYMENT-WEIGHT))
            (audit-score (* (get total-audits-passed dev-profile) AUDIT-WEIGHT))
            (bounty-score (* (get total-bounties-resolved dev-profile) BOUNTY-RESPONSE-WEIGHT))
            (total-score (+ (+ deployment-score audit-score) bounty-score))
        )
        (ok (map-set developers developer
            (merge dev-profile { reputation-score: total-score })
        ))
    )
)

;; read only functions
;;

;; Get developer profile
(define-read-only (get-developer-profile (developer principal))
    (ok (map-get? developers developer))
)

;; Get deployment details
(define-read-only (get-deployment (deployment-id uint))
    (ok (map-get? deployments deployment-id))
)

;; Get audit details
(define-read-only (get-audit (audit-id uint))
    (ok (map-get? security-audits audit-id))
)

;; Get bounty details
(define-read-only (get-bounty (bounty-id uint))
    (ok (map-get? bug-bounty-responses bounty-id))
)

;; Get developer's deployment by index
(define-read-only (get-developer-deployment (developer principal) (index uint))
    (let
        (
            (deployment-id (map-get? developer-deployments { developer: developer, deployment-index: index }))
        )
        (match deployment-id
            id (ok (map-get? deployments id))
            (ok none)
        )
    )
)

;; Get developer's audit by index
(define-read-only (get-developer-audit (developer principal) (index uint))
    (let
        (
            (audit-id (map-get? developer-audits { developer: developer, audit-index: index }))
        )
        (match audit-id
            id (ok (map-get? security-audits id))
            (ok none)
        )
    )
)

;; Get developer's bounty by index
(define-read-only (get-developer-bounty (developer principal) (index uint))
    (let
        (
            (bounty-id (map-get? developer-bounties { developer: developer, bounty-index: index }))
        )
        (match bounty-id
            id (ok (map-get? bug-bounty-responses id))
            (ok none)
        )
    )
)

;; Get reputation score
(define-read-only (get-reputation-score (developer principal))
    (match (map-get? developers developer)
        dev-profile (ok (get reputation-score dev-profile))
        ERR-DEVELOPER-NOT-FOUND
    )
)

;; Check if address is a verifier
(define-read-only (is-verifier (address principal))
    (match (map-get? verifiers address)
        verifier-data (get is-active verifier-data)
        false
    )
)

;; Check if address is an admin
(define-read-only (is-admin (address principal))
    (default-to false (map-get? admins address))
)

;; private functions
;;

;; Check if caller is authorized verifier
(define-private (is-authorized-verifier (address principal))
    (match (map-get? verifiers address)
        verifier-data (get is-active verifier-data)
        false
    )
)
