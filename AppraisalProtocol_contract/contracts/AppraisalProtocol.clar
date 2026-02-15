;; title: AppraisalProtocol
;; version: 1.0.0
;; summary: Arbitration infrastructure for real estate appraisal disputes
;; description: This contract provides a decentralized system for resolving real estate
;; appraisal disputes through expert validators and immutable evidence submission for
;; taxation equity determination.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DISPUTE-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-REGISTERED (err u102))
(define-constant ERR-NOT-VALIDATOR (err u103))
(define-constant ERR-DISPUTE-CLOSED (err u104))
(define-constant ERR-INVALID-STATUS (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-INSUFFICIENT-STAKE (err u107))
(define-constant ERR-EVIDENCE-NOT-FOUND (err u108))
(define-constant ERR-INVALID-APPRAISAL (err u109))

;; Minimum stake required to become a validator (in microSTX)
(define-constant MIN-VALIDATOR-STAKE u1000000)

;; Data Variables
(define-data-var next-dispute-id uint u1)
(define-data-var next-evidence-id uint u1)
(define-data-var dispute-fee uint u100000) ;; Fee to create a dispute

;; Data Maps

;; Validator registry
(define-map validators
  principal
  {
    stake: uint,
    reputation-score: uint,
    cases-reviewed: uint,
    active: bool,
    joined-at: uint
  }
)

;; Dispute records
(define-map disputes
  uint ;; dispute-id
  {
    property-id: (string-ascii 64),
    complainant: principal,
    disputed-appraisal: uint,
    claimed-appraisal: uint,
    status: (string-ascii 20), ;; "open", "voting", "resolved", "closed"
    created-at: uint,
    resolved-at: (optional uint),
    final-appraisal: (optional uint),
    validator-count: uint
  }
)

;; Evidence submissions (immutable)
(define-map evidence
  uint ;; evidence-id
  {
    dispute-id: uint,
    submitter: principal,
    evidence-hash: (buff 32), ;; IPFS hash or similar
    description: (string-utf8 256),
    submitted-at: uint,
    evidence-type: (string-ascii 20) ;; "photo", "document", "assessment", "comparable"
  }
)

;; Link evidence to disputes
(define-map dispute-evidence
  {dispute-id: uint, evidence-id: uint}
  bool
)

;; Validator votes on disputes
(define-map votes
  {dispute-id: uint, validator: principal}
  {
    appraisal-vote: uint,
    rationale-hash: (buff 32),
    voted-at: uint
  }
)

;; Track dispute outcomes for taxation equity
(define-map dispute-outcomes
  uint ;; dispute-id
  {
    original-tax-base: uint,
    adjusted-tax-base: uint,
    adjustment-percentage: int,
    validators-consensus: uint ;; percentage of validators in agreement
  }
)

;; Public Functions

;; Register as a validator with required stake
(define-public (register-validator (stake-amount uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (>= stake-amount MIN-VALIDATOR-STAKE) ERR-INSUFFICIENT-STAKE)
    (asserts! (is-none (map-get? validators caller)) ERR-ALREADY-REGISTERED)

    ;; In production, would transfer STX as stake
    (map-set validators caller {
      stake: stake-amount,
      reputation-score: u100,
      cases-reviewed: u0,
      active: true,
      joined-at: stacks-block-height
    })
    (ok true)
  )
)

;; Deactivate validator (can reactivate later)
(define-public (deactivate-validator)
  (let
    (
      (caller tx-sender)
      (validator-data (unwrap! (map-get? validators caller) ERR-NOT-VALIDATOR))
    )
    (map-set validators caller (merge validator-data {active: false}))
    (ok true)
  )
)

;; Create a new appraisal dispute
(define-public (create-dispute
    (property-id (string-ascii 64))
    (disputed-appraisal uint)
    (claimed-appraisal uint))
  (let
    (
      (dispute-id (var-get next-dispute-id))
      (caller tx-sender)
    )
    (asserts! (> claimed-appraisal u0) ERR-INVALID-APPRAISAL)
    (asserts! (> disputed-appraisal u0) ERR-INVALID-APPRAISAL)

    ;; In production, would charge dispute-fee

    (map-set disputes dispute-id {
      property-id: property-id,
      complainant: caller,
      disputed-appraisal: disputed-appraisal,
      claimed-appraisal: claimed-appraisal,
      status: "open",
      created-at: stacks-block-height,
      resolved-at: none,
      final-appraisal: none,
      validator-count: u0
    })

    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

;; Submit immutable evidence for a dispute
(define-public (submit-evidence
    (dispute-id uint)
    (evidence-hash (buff 32))
    (description (string-utf8 256))
    (evidence-type (string-ascii 20)))
  (let
    (
      (evidence-id (var-get next-evidence-id))
      (caller tx-sender)
      (dispute-data (unwrap! (map-get? disputes dispute-id) ERR-DISPUTE-NOT-FOUND))
    )
    (asserts! (not (is-eq (get status dispute-data) "closed")) ERR-DISPUTE-CLOSED)

    ;; Store evidence (immutable once submitted)
    (map-set evidence evidence-id {
      dispute-id: dispute-id,
      submitter: caller,
      evidence-hash: evidence-hash,
      description: description,
      submitted-at: stacks-block-height,
      evidence-type: evidence-type
    })

    ;; Link evidence to dispute
    (map-set dispute-evidence {dispute-id: dispute-id, evidence-id: evidence-id} true)

    (var-set next-evidence-id (+ evidence-id u1))
    (ok evidence-id)
  )
)

;; Validator submits their appraisal vote
(define-public (submit-vote
    (dispute-id uint)
    (appraisal-vote uint)
    (rationale-hash (buff 32)))
  (let
    (
      (caller tx-sender)
      (dispute-data (unwrap! (map-get? disputes dispute-id) ERR-DISPUTE-NOT-FOUND))
      (validator-data (unwrap! (map-get? validators caller) ERR-NOT-VALIDATOR))
    )
    (asserts! (get active validator-data) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq (get status dispute-data) "open")
                  (is-eq (get status dispute-data) "voting")) ERR-DISPUTE-CLOSED)
    (asserts! (is-none (map-get? votes {dispute-id: dispute-id, validator: caller}))
              ERR-ALREADY-VOTED)
    (asserts! (> appraisal-vote u0) ERR-INVALID-APPRAISAL)

    ;; Record the vote
    (map-set votes {dispute-id: dispute-id, validator: caller} {
      appraisal-vote: appraisal-vote,
      rationale-hash: rationale-hash,
      voted-at: stacks-block-height
    })

    ;; Update dispute status and validator count
    (map-set disputes dispute-id
      (merge dispute-data {
        status: "voting",
        validator-count: (+ (get validator-count dispute-data) u1)
      })
    )

    ;; Update validator stats
    (map-set validators caller
      (merge validator-data {
        cases-reviewed: (+ (get cases-reviewed validator-data) u1)
      })
    )

    (ok true)
  )
)

;; Resolve dispute based on validator votes (simplified consensus)
(define-public (resolve-dispute (dispute-id uint))
  (let
    (
      (caller tx-sender)
      (dispute-data (unwrap! (map-get? disputes dispute-id) ERR-DISPUTE-NOT-FOUND))
    )
    ;; Only contract owner or complainant can trigger resolution
    (asserts! (or (is-eq caller CONTRACT-OWNER)
                  (is-eq caller (get complainant dispute-data)))
              ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status dispute-data) "voting") ERR-INVALID-STATUS)
    (asserts! (>= (get validator-count dispute-data) u3) ERR-INVALID-STATUS) ;; Minimum 3 validators

    ;; In a real implementation, would calculate weighted average of votes
    ;; For now, using the disputed appraisal as placeholder
    (let
      (
        (final-value (get disputed-appraisal dispute-data))
        (original-value (get disputed-appraisal dispute-data))
        (adjustment (- (to-int final-value) (to-int original-value)))
        (adjustment-pct (if (> original-value u0)
                           (/ (* adjustment 100) (to-int original-value))
                           0))
      )

      ;; Update dispute status
      (map-set disputes dispute-id
        (merge dispute-data {
          status: "resolved",
          resolved-at: (some stacks-block-height),
          final-appraisal: (some final-value)
        })
      )

      ;; Record outcome for taxation equity tracking
      (map-set dispute-outcomes dispute-id {
        original-tax-base: original-value,
        adjusted-tax-base: final-value,
        adjustment-percentage: adjustment-pct,
        validators-consensus: u100 ;; Simplified - would calculate actual consensus
      })

      (ok final-value)
    )
  )
)

;; Close a dispute (admin function)
(define-public (close-dispute (dispute-id uint))
  (let
    (
      (caller tx-sender)
      (dispute-data (unwrap! (map-get? disputes dispute-id) ERR-DISPUTE-NOT-FOUND))
    )
    (asserts! (is-eq caller CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set disputes dispute-id (merge dispute-data {status: "closed"}))
    (ok true)
  )
)

;; Read-Only Functions

;; Get validator information
(define-read-only (get-validator (validator principal))
  (ok (map-get? validators validator))
)

;; Get dispute details
(define-read-only (get-dispute (dispute-id uint))
  (ok (map-get? disputes dispute-id))
)

;; Get evidence details
(define-read-only (get-evidence (evidence-id uint))
  (ok (map-get? evidence evidence-id))
)

;; Check if evidence is linked to dispute
(define-read-only (is-evidence-linked (dispute-id uint) (evidence-id uint))
  (ok (default-to false (map-get? dispute-evidence {dispute-id: dispute-id, evidence-id: evidence-id})))
)

;; Get validator's vote on a dispute
(define-read-only (get-vote (dispute-id uint) (validator principal))
  (ok (map-get? votes {dispute-id: dispute-id, validator: validator}))
)

;; Get dispute outcome
(define-read-only (get-dispute-outcome (dispute-id uint))
  (ok (map-get? dispute-outcomes dispute-id))
)

;; Check if principal is an active validator
(define-read-only (is-active-validator (validator principal))
  (match (map-get? validators validator)
    validator-data (ok (get active validator-data))
    (ok false)
  )
)

;; Get current dispute fee
(define-read-only (get-dispute-fee)
  (ok (var-get dispute-fee))
)

;; Get next dispute ID
(define-read-only (get-next-dispute-id)
  (ok (var-get next-dispute-id))
)

;; Get next evidence ID
(define-read-only (get-next-evidence-id)
  (ok (var-get next-evidence-id))
)

;; Admin function to update dispute fee
(define-public (set-dispute-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set dispute-fee new-fee)
    (ok true)
  )
)
