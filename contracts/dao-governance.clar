;; EcoTour DAO Governance Contract
;; Manages decentralized governance for sustainable wildlife tourism

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_VOTING_PERIOD_ENDED (err u102))
(define-constant ERR_VOTING_PERIOD_ACTIVE (err u103))
(define-constant ERR_ALREADY_VOTED (err u104))
(define-constant ERR_INSUFFICIENT_TOKENS (err u105))
(define-constant ERR_PROPOSAL_NOT_APPROVED (err u106))
(define-constant ERR_EXECUTION_DELAY_NOT_MET (err u107))
(define-constant ERR_ALREADY_EXECUTED (err u108))
(define-constant ERR_NOT_MEMBER (err u109))
(define-constant ERR_INVALID_THRESHOLD (err u110))

;; Proposal status constants
(define-constant STATUS_ACTIVE "active")
(define-constant STATUS_PASSED "passed")
(define-constant STATUS_FAILED "failed")
(define-constant STATUS_EXECUTED "executed")

;; Proposal categories
(define-constant CATEGORY_CONSERVATION "conservation")
(define-constant CATEGORY_PLATFORM "platform")
(define-constant CATEGORY_TREASURY "treasury")

;; Governance parameters
(define-constant VOTING_THRESHOLD u51) ;; 51% of total tokens
(define-constant MIN_EXECUTION_DELAY u86400) ;; 24 hours in seconds
(define-constant MAX_VOTING_PERIOD u2592000) ;; 30 days in seconds
(define-constant MIN_PROPOSAL_THRESHOLD u100) ;; Minimum tokens to create proposal

;; Data variables
(define-data-var dao-admin principal CONTRACT_OWNER)
(define-data-var total-proposals uint u0)
(define-data-var total-eco-tokens uint u1000000) ;; 1M total ECO tokens
(define-data-var treasury-balance uint u0)

;; Member management
(define-map dao-members
  principal
  {
    eco-tokens: uint,
    reputation-score: uint,
    member-since: uint,
    is-active: bool,
    total-votes-cast: uint,
    conservation-contributions: uint
  }
)

;; Proposal structure
(define-map proposals
  uint ;; proposal-id
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 20),
    votes-for: uint,
    votes-against: uint,
    total-votes: uint,
    status: (string-ascii 20),
    created-at: uint,
    voting-ends: uint,
    execution-delay: uint,
    conservation-impact: (optional uint),
    funding-required: uint,
    executed-at: (optional uint)
  }
)

;; Vote tracking
(define-map votes
  {proposal-id: uint, voter: principal}
  {
    support: bool,
    token-weight: uint,
    voted-at: uint,
    justification: (optional (string-ascii 200))
  }
)

;; Conservation projects tracking
(define-map conservation-projects
  uint ;; project-id
  {
    proposal-id: uint,
    title: (string-ascii 100),
    location: (string-ascii 100),
    target-species: (list 5 (string-ascii 30)),
    funding-allocated: uint,
    expected-impact: (string-ascii 200),
    status: (string-ascii 20),
    created-at: uint
  }
)

;; Admin functions
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get dao-admin)) ERR_NOT_AUTHORIZED)
    (var-set dao-admin new-admin)
    (ok true)
  )
)

;; Member management functions
(define-public (join-dao (initial-tokens uint))
  (begin
    (asserts! (>= initial-tokens u10) ERR_INSUFFICIENT_TOKENS)
    (asserts! (is-none (map-get? dao-members tx-sender)) ERR_NOT_AUTHORIZED)
    
    (map-set dao-members tx-sender {
      eco-tokens: initial-tokens,
      reputation-score: u50,
      member-since: burn-block-height,
      is-active: true,
      total-votes-cast: u0,
      conservation-contributions: u0
    })
    
    (ok true)
  )
)

(define-public (update-member-tokens (member principal) (new-tokens uint))
  (let (
    (member-info (unwrap! (map-get? dao-members member) ERR_NOT_MEMBER))
  )
    (begin
      (asserts! (or (is-eq tx-sender (var-get dao-admin)) (is-eq tx-sender member)) ERR_NOT_AUTHORIZED)
      
      (map-set dao-members member (merge member-info {
        eco-tokens: new-tokens
      }))
      
      (ok new-tokens)
    )
  )
)

;; Proposal creation and management
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 20))
  (voting-period uint)
  (execution-delay uint)
  (funding-required uint)
  (conservation-impact (optional uint))
)
  (let (
    (proposal-id (+ (var-get total-proposals) u1))
    (member-info (unwrap! (map-get? dao-members tx-sender) ERR_NOT_MEMBER))
  )
    (begin
      (asserts! (get is-active member-info) ERR_NOT_AUTHORIZED)
      (asserts! (>= (get eco-tokens member-info) MIN_PROPOSAL_THRESHOLD) ERR_INSUFFICIENT_TOKENS)
      (asserts! (<= voting-period MAX_VOTING_PERIOD) ERR_INVALID_THRESHOLD)
      (asserts! (>= execution-delay MIN_EXECUTION_DELAY) ERR_INVALID_THRESHOLD)
      
      (map-set proposals proposal-id {
        creator: tx-sender,
        title: title,
        description: description,
        category: category,
        votes-for: u0,
        votes-against: u0,
        total-votes: u0,
        status: STATUS_ACTIVE,
        created-at: burn-block-height,
        voting-ends: (+ burn-block-height voting-period),
        execution-delay: execution-delay,
        conservation-impact: conservation-impact,
        funding-required: funding-required,
        executed-at: none
      })
      
      (var-set total-proposals proposal-id)
      (ok proposal-id)
    )
  )
)

;; Voting functions
(define-public (vote-on-proposal
  (proposal-id uint)
  (support bool)
  (justification (optional (string-ascii 200)))
)
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (member-info (unwrap! (map-get? dao-members tx-sender) ERR_NOT_MEMBER))
    (existing-vote (map-get? votes {proposal-id: proposal-id, voter: tx-sender}))
    (token-weight (get eco-tokens member-info))
  )
    (begin
      (asserts! (get is-active member-info) ERR_NOT_AUTHORIZED)
      (asserts! (> token-weight u0) ERR_INSUFFICIENT_TOKENS)
      (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)
      (asserts! (<= burn-block-height (get voting-ends proposal)) ERR_VOTING_PERIOD_ENDED)
      (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_VOTING_PERIOD_ENDED)
      
      ;; Record vote
      (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
        support: support,
        token-weight: token-weight,
        voted-at: burn-block-height,
        justification: justification
      })
      
      ;; Update proposal vote counts
      (map-set proposals proposal-id (merge proposal {
        votes-for: (if support (+ (get votes-for proposal) token-weight) (get votes-for proposal)),
        votes-against: (if support (get votes-against proposal) (+ (get votes-against proposal) token-weight)),
        total-votes: (+ (get total-votes proposal) token-weight)
      }))
      
      ;; Update member voting history
      (map-set dao-members tx-sender (merge member-info {
        total-votes-cast: (+ (get total-votes-cast member-info) u1)
      }))
      
      (ok true)
    )
  )
)

;; Finalize proposal voting
(define-public (finalize-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (votes-for (get votes-for proposal))
    (total-tokens (var-get total-eco-tokens))
    (threshold-met (>= (* votes-for u100) (* total-tokens VOTING_THRESHOLD)))
  )
    (begin
      (asserts! (> burn-block-height (get voting-ends proposal)) ERR_VOTING_PERIOD_ACTIVE)
      (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_ALREADY_EXECUTED)
      
      (map-set proposals proposal-id (merge proposal {
        status: (if threshold-met STATUS_PASSED STATUS_FAILED)
      }))
      
      (ok threshold-met)
    )
  )
)

;; Execute approved proposals
(define-public (execute-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
  )
    (begin
      (asserts! (is-eq (get status proposal) STATUS_PASSED) ERR_PROPOSAL_NOT_APPROVED)
      (asserts! (> burn-block-height (+ (get voting-ends proposal) (get execution-delay proposal))) ERR_EXECUTION_DELAY_NOT_MET)
      (asserts! (is-none (get executed-at proposal)) ERR_ALREADY_EXECUTED)
      
      ;; Execute based on category
      (if (is-eq (get category proposal) CATEGORY_CONSERVATION)
        (unwrap! (execute-conservation-proposal proposal-id proposal) ERR_NOT_AUTHORIZED)
        (if (is-eq (get category proposal) CATEGORY_TREASURY)
          (unwrap! (execute-treasury-proposal proposal-id proposal) ERR_NOT_AUTHORIZED)
          (unwrap! (execute-platform-proposal proposal-id proposal) ERR_NOT_AUTHORIZED)
        )
      )
      
      (map-set proposals proposal-id (merge proposal {
        status: STATUS_EXECUTED,
        executed-at: (some burn-block-height)
      }))
      
      (ok true)
    )
  )
)

;; Treasury management
(define-public (deposit-to-treasury (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok amount)
  )
)

;; Read-only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get member information
(define-read-only (get-member-info (member principal))
  (map-get? dao-members member)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get total proposals count
(define-read-only (get-total-proposals)
  (var-get total-proposals)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

;; Check if voting period is active
(define-read-only (is-voting-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (<= burn-block-height (get voting-ends proposal))
    false
  )
)

;; Get conservation project details
(define-read-only (get-conservation-project (project-id uint))
  (map-get? conservation-projects project-id)
)

;; Private helper functions

(define-private (execute-conservation-proposal (proposal-id uint) (proposal {creator: principal, title: (string-ascii 100), description: (string-ascii 500), category: (string-ascii 20), votes-for: uint, votes-against: uint, total-votes: uint, status: (string-ascii 20), created-at: uint, voting-ends: uint, execution-delay: uint, conservation-impact: (optional uint), funding-required: uint, executed-at: (optional uint)}))
  (let (
    (project-id proposal-id) ;; Use proposal-id as project-id for simplicity
  )
    (begin
      ;; Create conservation project record
      (map-set conservation-projects project-id {
        proposal-id: proposal-id,
        title: (get title proposal),
        location: "TBD", ;; To be determined by execution
        target-species: (list),
        funding-allocated: (get funding-required proposal),
        expected-impact: "Conservation project approved by DAO",
        status: "approved",
        created-at: burn-block-height
      })
      
      ;; Transfer funds if required
      (if (> (get funding-required proposal) u0)
        (begin
          (asserts! (>= (var-get treasury-balance) (get funding-required proposal)) ERR_INSUFFICIENT_TOKENS)
          (var-set treasury-balance (- (var-get treasury-balance) (get funding-required proposal)))
          (ok true)
        )
        (ok true)
      )
    )
  )
)

(define-private (execute-treasury-proposal (proposal-id uint) (proposal {creator: principal, title: (string-ascii 100), description: (string-ascii 500), category: (string-ascii 20), votes-for: uint, votes-against: uint, total-votes: uint, status: (string-ascii 20), created-at: uint, voting-ends: uint, execution-delay: uint, conservation-impact: (optional uint), funding-required: uint, executed-at: (optional uint)}))
  (begin
    ;; Treasury proposals can modify treasury parameters
    ;; For now, just mark as executed
    (ok true)
  )
)

(define-private (execute-platform-proposal (proposal-id uint) (proposal {creator: principal, title: (string-ascii 100), description: (string-ascii 500), category: (string-ascii 20), votes-for: uint, votes-against: uint, total-votes: uint, status: (string-ascii 20), created-at: uint, voting-ends: uint, execution-delay: uint, conservation-impact: (optional uint), funding-required: uint, executed-at: (optional uint)}))
  (begin
    ;; Platform proposals can modify platform parameters
    ;; For now, just mark as executed
    (ok true)
  )
)

;; title: dao-governance
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

