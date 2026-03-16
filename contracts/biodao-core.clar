;; BioDAO Core Contract
;; A decentralized autonomous organization for funding medical research projects

;; ===================================
;; CONSTANTS
;; ===================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_VOTED (err u102))
(define-constant ERR_VOTING_PERIOD_ENDED (err u103))
(define-constant ERR_VOTING_PERIOD_ACTIVE (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))
(define-constant ERR_PROPOSAL_NOT_APPROVED (err u106))
(define-constant ERR_PROPOSAL_ALREADY_EXECUTED (err u107))
(define-constant ERR_INVALID_AMOUNT (err u108))
(define-constant ERR_NOT_MEMBER (err u109))
(define-constant ERR_INVALID_VOTING_PERIOD (err u110))

(define-constant VOTING_PERIOD u1440) ;; 1440 blocks (~10 days)
(define-constant MIN_QUORUM u50) ;; 50% quorum requirement
(define-constant INITIAL_GOVERNANCE_TOKENS u1000000) ;; 1M tokens per member

;; ===================================
;; DATA STRUCTURES
;; ===================================

;; Proposal data structure
(define-map proposals
    { proposal-id: uint }
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        researcher: principal,
        funding-amount: uint,
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        status: (string-ascii 20), ;; "active", "approved", "rejected", "executed"
        created-at: uint
    }
)

;; Member data structure
(define-map members
    { member: principal }
    {
        governance-tokens: uint,
        joined-at: uint,
        is-active: bool
    }
)

;; Vote tracking
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: bool, ;; true for yes, false for no
        voting-power: uint,
        voted-at: uint
    }
)

;; Treasury balance
(define-data-var treasury-balance uint u0)

;; Proposal counter
(define-data-var proposal-counter uint u0)

;; Total governance tokens in circulation
(define-data-var total-governance-tokens uint u0)

;; DAO parameters
(define-data-var voting-period-length uint VOTING_PERIOD)
(define-data-var quorum-threshold uint MIN_QUORUM)

;; ===================================
;; PRIVATE FUNCTIONS
;; ===================================

;; Check if caller is a DAO member
(define-private (is-member (caller principal))
    (match (map-get? members { member: caller })
        member-data (get is-active member-data)
        false
    )
)

;; Get member's governance tokens
(define-private (get-member-tokens (member principal))
    (match (map-get? members { member: member })
        member-data (get governance-tokens member-data)
        u0
    )
)

;; Calculate if proposal meets quorum and passes
(define-private (proposal-passes (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal-data 
        (let (
            (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
            (total-possible-votes (var-get total-governance-tokens))
            (quorum-met (>= (* total-votes u100) (* total-possible-votes (var-get quorum-threshold))))
            (majority-yes (> (get votes-for proposal-data) (get votes-against proposal-data)))
        )
            (and quorum-met majority-yes)
        )
        false
    )
)

;; Check if voting period has ended
(define-private (voting-period-ended (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal-data (>= stacks-block-height (get end-block proposal-data))
        true
    )
)

;; Check if voting period is active
(define-private (voting-period-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal-data 
        (and 
            (>= stacks-block-height (get start-block proposal-data))
            (< stacks-block-height (get end-block proposal-data))
        )
        false
    )
)

;; Update proposal status based on votes
(define-private (update-proposal-status (proposal-id uint))
    (if (voting-period-ended proposal-id)
        (if (proposal-passes proposal-id)
            (map-set proposals { proposal-id: proposal-id }
                (merge (unwrap-panic (map-get? proposals { proposal-id: proposal-id }))
                    { status: "approved" }
                )
            )
            (map-set proposals { proposal-id: proposal-id }
                (merge (unwrap-panic (map-get? proposals { proposal-id: proposal-id }))
                    { status: "rejected" }
                )
            )
        )
        true
    )
)

;; ===================================
;; PUBLIC FUNCTIONS - MEMBER MANAGEMENT
;; ===================================

;; Join the DAO as a new member
(define-public (join-dao)
    (let (
        (caller tx-sender)
        (existing-member (map-get? members { member: caller }))
    )
        (if (is-some existing-member)
            (err u999) ;; Already a member
            (begin
                (map-set members { member: caller }
                    {
                        governance-tokens: INITIAL_GOVERNANCE_TOKENS,
                        joined-at: stacks-block-height,
                        is-active: true
                    }
                )
                (var-set total-governance-tokens (+ (var-get total-governance-tokens) INITIAL_GOVERNANCE_TOKENS))
                (ok true)
            )
        )
    )
)

;; Get member information
(define-read-only (get-member-info (member principal))
    (map-get? members { member: member })
)

;; ===================================
;; PUBLIC FUNCTIONS - PROPOSAL MANAGEMENT
;; ===================================

;; Submit a new research funding proposal
(define-public (submit-proposal (title (string-ascii 100)) (description (string-ascii 500)) (funding-amount uint))
    (let (
        (caller tx-sender)
        (new-proposal-id (+ (var-get proposal-counter) u1))
        (start-block (+ stacks-block-height u1))
        (end-block (+ start-block (var-get voting-period-length)))
    )
        (asserts! (> funding-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (is-member caller) ERR_NOT_MEMBER)
        
        (map-set proposals { proposal-id: new-proposal-id }
            {
                title: title,
                description: description,
                researcher: caller,
                funding-amount: funding-amount,
                votes-for: u0,
                votes-against: u0,
                start-block: start-block,
                end-block: end-block,
                status: "active",
                created-at: stacks-block-height
            }
        )
        
        (var-set proposal-counter new-proposal-id)
        (ok new-proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
    (let (
        (caller tx-sender)
        (voting-power (get-member-tokens caller))
        (existing-vote (map-get? votes { proposal-id: proposal-id, voter: caller }))
        (proposal-data (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
    )
        (asserts! (is-member caller) ERR_NOT_MEMBER)
        (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)
        (asserts! (voting-period-active proposal-id) ERR_VOTING_PERIOD_ENDED)
        
        ;; Record the vote
        (map-set votes { proposal-id: proposal-id, voter: caller }
            {
                vote: vote,
                voting-power: voting-power,
                voted-at: stacks-block-height
            }
        )
        
        ;; Update proposal vote counts
        (if vote
            (map-set proposals { proposal-id: proposal-id }
                (merge proposal-data
                    { votes-for: (+ (get votes-for proposal-data) voting-power) }
                )
            )
            (map-set proposals { proposal-id: proposal-id }
                (merge proposal-data
                    { votes-against: (+ (get votes-against proposal-data) voting-power) }
                )
            )
        )
        
        (ok true)
    )
)

;; Execute an approved proposal and distribute funds
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal-data (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
        (funding-amount (get funding-amount proposal-data))
        (researcher (get researcher proposal-data))
    )
        (asserts! (voting-period-ended proposal-id) ERR_VOTING_PERIOD_ACTIVE)
        (asserts! (update-proposal-status proposal-id) (err u999))
        
        (let (
            (updated-proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
        )
            (asserts! (is-eq (get status updated-proposal) "approved") ERR_PROPOSAL_NOT_APPROVED)
            (asserts! (>= (var-get treasury-balance) funding-amount) ERR_INSUFFICIENT_FUNDS)
            
            ;; Transfer funds to researcher
            (var-set treasury-balance (- (var-get treasury-balance) funding-amount))
            
            ;; Mark proposal as executed
            (map-set proposals { proposal-id: proposal-id }
                (merge updated-proposal { status: "executed" })
            )
            
            (ok funding-amount)
        )
    )
)

;; ===================================
;; PUBLIC FUNCTIONS - TREASURY MANAGEMENT
;; ===================================

;; Deposit funds to treasury (admin only)
(define-public (deposit-to-treasury (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok (var-get treasury-balance))
    )
)

;; Emergency withdrawal (admin only)
(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= (var-get treasury-balance) amount) ERR_INSUFFICIENT_FUNDS)
        (var-set treasury-balance (- (var-get treasury-balance) amount))
        (ok amount)
    )
)

;; ===================================
;; PUBLIC FUNCTIONS - GOVERNANCE
;; ===================================

;; Update voting period length (admin only)
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> new-period u0) ERR_INVALID_VOTING_PERIOD)
        (var-set voting-period-length new-period)
        (ok new-period)
    )
)

;; Update quorum threshold (admin only)
(define-public (set-quorum-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (and (> new-threshold u0) (<= new-threshold u100)) (err u999))
        (var-set quorum-threshold new-threshold)
        (ok new-threshold)
    )
)

;; ===================================
;; READ-ONLY FUNCTIONS
;; ===================================

;; Get proposal details
(define-read-only (get-proposal-details (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get vote details
(define-read-only (get-vote-details (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
    (var-get proposal-counter)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get total governance tokens
(define-read-only (get-total-governance-tokens)
    (var-get total-governance-tokens)
)

;; Get current voting period length
(define-read-only (get-voting-period-length)
    (var-get voting-period-length)
)

;; Get current quorum threshold
(define-read-only (get-quorum-threshold)
    (var-get quorum-threshold)
)

;; Check if proposal has passed
(define-read-only (has-proposal-passed (proposal-id uint))
    (and (voting-period-ended proposal-id) (proposal-passes proposal-id))
)

;; Get proposal status with real-time updates
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal-data
        (let (
            (current-status (get status proposal-data))
        )
            (if (and (is-eq current-status "active") (voting-period-ended proposal-id))
                (if (proposal-passes proposal-id)
                    "approved"
                    "rejected"
                )
                current-status
            )
        )
        "not-found"
    )
)

