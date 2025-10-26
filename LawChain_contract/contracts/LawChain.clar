;; title: LawChain
;; version: 1.0.0
;; summary: A decentralized governance framework for codifying community laws
;; description: This contract enables communities to propose, vote on, amend, and enforce
;;              laws through a transparent blockchain-based governance system.

;; ============================================
;; Constants
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-LAW-NOT-FOUND (err u102))
(define-constant ERR-VOTING-CLOSED (err u103))
(define-constant ERR-VOTING-ACTIVE (err u104))
(define-constant ERR-INSUFFICIENT-VOTES (err u105))
(define-constant ERR-LAW-NOT-ACTIVE (err u106))
(define-constant ERR-INVALID-PARAMETERS (err u107))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u108))
(define-constant ERR-ALREADY-ENFORCED (err u109))

;; Governance parameters
(define-constant CONTRACT-OWNER tx-sender)
(define-constant VOTING-PERIOD u1440) ;; blocks (~10 days)
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of eligible voters
(define-constant APPROVAL-THRESHOLD u60) ;; 60% approval needed

;; Law status
(define-constant STATUS-PROPOSED u1)
(define-constant STATUS-ACTIVE u2)
(define-constant STATUS-REPEALED u3)
(define-constant STATUS-AMENDED u4)

;; ============================================
;; Data Variables
;; ============================================

(define-data-var law-id-nonce uint u0)
(define-data-var proposal-id-nonce uint u0)
(define-data-var total-governance-members uint u0)

;; ============================================
;; Data Maps
;; ============================================

;; Law storage
(define-map laws
    uint ;; law-id
    {
        title: (string-ascii 100),
        description: (string-utf8 500),
        proposer: principal,
        status: uint,
        enacted-at: uint,
        votes-for: uint,
        votes-against: uint,
        category: (string-ascii 50)
    }
)

;; Amendment proposals
(define-map amendment-proposals
    uint ;; proposal-id
    {
        law-id: uint,
        new-description: (string-utf8 500),
        proposer: principal,
        voting-end: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool
    }
)

;; Voter records for laws
(define-map law-votes
    { law-id: uint, voter: principal }
    { vote: bool, voted-at: uint }
)

;; Voter records for amendments
(define-map amendment-votes
    { proposal-id: uint, voter: principal }
    { vote: bool, voted-at: uint }
)

;; Governance membership
(define-map governance-members
    principal
    {
        joined-at: uint,
        reputation: uint,
        is-active: bool
    }
)

;; Enforcement records
(define-map enforcement-actions
    { law-id: uint, enforcer: principal, target: principal }
    {
        enforced-at: uint,
        reason: (string-utf8 200),
        resolved: bool
    }
)

;; Law voting periods
(define-map law-voting-periods
    uint ;; law-id
    { start: uint, end: uint }
)

;; ============================================
;; Governance Membership Functions
;; ============================================

;; Join the governance system
(define-public (join-governance)
    (let
        (
            (sender tx-sender)
        )
        (asserts! (is-none (map-get? governance-members sender)) ERR-NOT-AUTHORIZED)
        (map-set governance-members sender {
            joined-at: stacks-block-height,
            reputation: u0,
            is-active: true
        })
        (var-set total-governance-members (+ (var-get total-governance-members) u1))
        (ok true)
    )
)

;; Check if address is governance member
(define-read-only (is-governance-member (address principal))
    (match (map-get? governance-members address)
        member (get is-active member)
        false
    )
)

;; Get member info
(define-read-only (get-member-info (address principal))
    (map-get? governance-members address)
)

;; ============================================
;; Law Proposal Functions
;; ============================================

;; Propose a new law
(define-public (propose-law (title (string-ascii 100)) (description (string-utf8 500)) (category (string-ascii 50)))
    (let
        (
            (new-law-id (+ (var-get law-id-nonce) u1))
            (sender tx-sender)
            (voting-end (+ stacks-block-height VOTING-PERIOD))
        )
        ;; Verify sender is governance member
        (asserts! (is-governance-member sender) ERR-NOT-AUTHORIZED)

        ;; Create the law proposal
        (map-set laws new-law-id {
            title: title,
            description: description,
            proposer: sender,
            status: STATUS-PROPOSED,
            enacted-at: u0,
            votes-for: u0,
            votes-against: u0,
            category: category
        })

        ;; Set voting period
        (map-set law-voting-periods new-law-id {
            start: stacks-block-height,
            end: voting-end
        })

        ;; Update nonce
        (var-set law-id-nonce new-law-id)

        (ok new-law-id)
    )
)

;; Vote on a proposed law
(define-public (vote-on-law (law-id uint) (vote-for bool))
    (let
        (
            (sender tx-sender)
            (law (unwrap! (map-get? laws law-id) ERR-LAW-NOT-FOUND))
            (voting-period (unwrap! (map-get? law-voting-periods law-id) ERR-LAW-NOT-FOUND))
        )
        ;; Verify sender is governance member
        (asserts! (is-governance-member sender) ERR-NOT-AUTHORIZED)

        ;; Check voting is still active
        (asserts! (<= stacks-block-height (get end voting-period)) ERR-VOTING-CLOSED)

        ;; Check law is in proposed status
        (asserts! (is-eq (get status law) STATUS-PROPOSED) ERR-VOTING-CLOSED)

        ;; Check hasn't already voted
        (asserts! (is-none (map-get? law-votes { law-id: law-id, voter: sender })) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set law-votes { law-id: law-id, voter: sender } {
            vote: vote-for,
            voted-at: stacks-block-height
        })

        ;; Update vote counts
        (map-set laws law-id (merge law {
            votes-for: (if vote-for (+ (get votes-for law) u1) (get votes-for law)),
            votes-against: (if vote-for (get votes-against law) (+ (get votes-against law) u1))
        }))

        (ok true)
    )
)

;; Finalize voting and enact law if passed
(define-public (finalize-law (law-id uint))
    (let
        (
            (law (unwrap! (map-get? laws law-id) ERR-LAW-NOT-FOUND))
            (voting-period (unwrap! (map-get? law-voting-periods law-id) ERR-LAW-NOT-FOUND))
            (total-votes (+ (get votes-for law) (get votes-against law)))
            (total-members (var-get total-governance-members))
            (quorum-needed (/ (* total-members QUORUM-PERCENTAGE) u100))
            (approval-rate (if (> total-votes u0) (/ (* (get votes-for law) u100) total-votes) u0))
        )
        ;; Check voting period has ended
        (asserts! (> stacks-block-height (get end voting-period)) ERR-VOTING-ACTIVE)

        ;; Check law is still in proposed status
        (asserts! (is-eq (get status law) STATUS-PROPOSED) ERR-VOTING-CLOSED)

        ;; Check quorum met and approval threshold reached
        (if (and (>= total-votes quorum-needed) (>= approval-rate APPROVAL-THRESHOLD))
            ;; Law passed - enact it
            (begin
                (map-set laws law-id (merge law {
                    status: STATUS-ACTIVE,
                    enacted-at: stacks-block-height
                }))
                (ok { passed: true, votes-for: (get votes-for law), votes-against: (get votes-against law) })
            )
            ;; Law failed
            (begin
                (map-set laws law-id (merge law {
                    status: STATUS-REPEALED
                }))
                (ok { passed: false, votes-for: (get votes-for law), votes-against: (get votes-against law) })
            )
        )
    )
)

;; ============================================
;; Amendment Functions
;; ============================================

;; Propose an amendment to an existing law
(define-public (propose-amendment (law-id uint) (new-description (string-utf8 500)))
    (let
        (
            (new-proposal-id (+ (var-get proposal-id-nonce) u1))
            (sender tx-sender)
            (law (unwrap! (map-get? laws law-id) ERR-LAW-NOT-FOUND))
        )
        ;; Verify sender is governance member
        (asserts! (is-governance-member sender) ERR-NOT-AUTHORIZED)

        ;; Verify law is active
        (asserts! (is-eq (get status law) STATUS-ACTIVE) ERR-LAW-NOT-ACTIVE)

        ;; Create amendment proposal
        (map-set amendment-proposals new-proposal-id {
            law-id: law-id,
            new-description: new-description,
            proposer: sender,
            voting-end: (+ stacks-block-height VOTING-PERIOD),
            votes-for: u0,
            votes-against: u0,
            executed: false
        })

        ;; Update nonce
        (var-set proposal-id-nonce new-proposal-id)

        (ok new-proposal-id)
    )
)

;; Vote on an amendment proposal
(define-public (vote-on-amendment (proposal-id uint) (vote-for bool))
    (let
        (
            (sender tx-sender)
            (proposal (unwrap! (map-get? amendment-proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
        ;; Verify sender is governance member
        (asserts! (is-governance-member sender) ERR-NOT-AUTHORIZED)

        ;; Check voting is still active
        (asserts! (<= stacks-block-height (get voting-end proposal)) ERR-VOTING-CLOSED)

        ;; Check hasn't already voted
        (asserts! (is-none (map-get? amendment-votes { proposal-id: proposal-id, voter: sender })) ERR-ALREADY-VOTED)

        ;; Check proposal not executed
        (asserts! (not (get executed proposal)) ERR-VOTING-CLOSED)

        ;; Record vote
        (map-set amendment-votes { proposal-id: proposal-id, voter: sender } {
            vote: vote-for,
            voted-at: stacks-block-height
        })

        ;; Update vote counts
        (map-set amendment-proposals proposal-id (merge proposal {
            votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
            votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1))
        }))

        (ok true)
    )
)

;; Execute an approved amendment
(define-public (execute-amendment (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? amendment-proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (law (unwrap! (map-get? laws (get law-id proposal)) ERR-LAW-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-members (var-get total-governance-members))
            (quorum-needed (/ (* total-members QUORUM-PERCENTAGE) u100))
            (approval-rate (if (> total-votes u0) (/ (* (get votes-for proposal) u100) total-votes) u0))
        )
        ;; Check voting period has ended
        (asserts! (> stacks-block-height (get voting-end proposal)) ERR-VOTING-ACTIVE)

        ;; Check not already executed
        (asserts! (not (get executed proposal)) ERR-ALREADY-ENFORCED)

        ;; Check quorum met and approval threshold reached
        (asserts! (and (>= total-votes quorum-needed) (>= approval-rate APPROVAL-THRESHOLD)) ERR-INSUFFICIENT-VOTES)

        ;; Update law with amendment
        (map-set laws (get law-id proposal) (merge law {
            description: (get new-description proposal),
            status: STATUS-AMENDED
        }))

        ;; Mark proposal as executed
        (map-set amendment-proposals proposal-id (merge proposal {
            executed: true
        }))

        (ok true)
    )
)

;; ============================================
;; Enforcement Functions
;; ============================================

;; Report a law enforcement action
(define-public (enforce-law (law-id uint) (target principal) (reason (string-utf8 200)))
    (let
        (
            (sender tx-sender)
            (law (unwrap! (map-get? laws law-id) ERR-LAW-NOT-FOUND))
        )
        ;; Verify sender is governance member
        (asserts! (is-governance-member sender) ERR-NOT-AUTHORIZED)

        ;; Verify law is active or amended
        (asserts! (or (is-eq (get status law) STATUS-ACTIVE) (is-eq (get status law) STATUS-AMENDED)) ERR-LAW-NOT-ACTIVE)

        ;; Record enforcement action
        (map-set enforcement-actions
            { law-id: law-id, enforcer: sender, target: target }
            {
                enforced-at: stacks-block-height,
                reason: reason,
                resolved: false
            }
        )

        (ok true)
    )
)

;; Resolve an enforcement action
(define-public (resolve-enforcement (law-id uint) (enforcer principal) (target principal))
    (let
        (
            (sender tx-sender)
            (action (unwrap! (map-get? enforcement-actions { law-id: law-id, enforcer: enforcer, target: target }) ERR-PROPOSAL-NOT-FOUND))
        )
        ;; Only enforcer or contract owner can resolve
        (asserts! (or (is-eq sender enforcer) (is-eq sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)

        ;; Mark as resolved
        (map-set enforcement-actions
            { law-id: law-id, enforcer: enforcer, target: target }
            (merge action { resolved: true })
        )

        (ok true)
    )
)

;; ============================================
;; Read-Only Functions
;; ============================================

;; Get law details
(define-read-only (get-law (law-id uint))
    (map-get? laws law-id)
)

;; Get amendment proposal details
(define-read-only (get-amendment-proposal (proposal-id uint))
    (map-get? amendment-proposals proposal-id)
)

;; Get law voting period
(define-read-only (get-voting-period (law-id uint))
    (map-get? law-voting-periods law-id)
)

;; Check if user voted on law
(define-read-only (has-voted-on-law (law-id uint) (voter principal))
    (is-some (map-get? law-votes { law-id: law-id, voter: voter }))
)

;; Check if user voted on amendment
(define-read-only (has-voted-on-amendment (proposal-id uint) (voter principal))
    (is-some (map-get? amendment-votes { proposal-id: proposal-id, voter: voter }))
)

;; Get enforcement action details
(define-read-only (get-enforcement-action (law-id uint) (enforcer principal) (target principal))
    (map-get? enforcement-actions { law-id: law-id, enforcer: enforcer, target: target })
)

;; Get total number of laws
(define-read-only (get-total-laws)
    (ok (var-get law-id-nonce))
)

;; Get total number of amendment proposals
(define-read-only (get-total-proposals)
    (ok (var-get proposal-id-nonce))
)

;; Get total governance members
(define-read-only (get-total-members)
    (ok (var-get total-governance-members))
)

;; Get governance parameters
(define-read-only (get-governance-parameters)
    (ok {
        voting-period: VOTING-PERIOD,
        quorum-percentage: QUORUM-PERCENTAGE,
        approval-threshold: APPROVAL-THRESHOLD
    })
)
