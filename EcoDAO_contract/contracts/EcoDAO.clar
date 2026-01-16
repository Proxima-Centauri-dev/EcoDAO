;; title: EcoDAO
;; version: 1.0.0
;; summary: Environmental governance contract for conservation funding
;; description: Facilitates conservation funding decisions and green initiative
;;              selection using oracle-fed impact metrics and participatory voting allocation

;; traits
;;

;; token definitions
;; Governance token for voting power
(define-fungible-token eco-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u1001))
(define-constant ERR-PROPOSAL-EXPIRED (err u1002))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u1003))
(define-constant ERR-ALREADY-VOTED (err u1004))
(define-constant ERR-INSUFFICIENT-TOKENS (err u1005))
(define-constant ERR-INVALID-AMOUNT (err u1006))
(define-constant ERR-ORACLE-NOT-AUTHORIZED (err u1007))
(define-constant ERR-INITIATIVE-NOT-FOUND (err u1008))
(define-constant ERR-PROPOSAL-STILL-ACTIVE (err u1009))
(define-constant ERR-ALREADY-EXECUTED (err u1010))
(define-constant ERR-QUORUM-NOT-MET (err u1011))
(define-constant ERR-INVALID-PROPOSAL-TYPE (err u1012))

;; Proposal types
(define-constant PROPOSAL-TYPE-FUNDING u1)
(define-constant PROPOSAL-TYPE-INITIATIVE u2)
(define-constant PROPOSAL-TYPE-GOVERNANCE u3)

;; Voting period in blocks (approximately 2 weeks)
(define-constant VOTING-PERIOD u2016)

;; Minimum quorum percentage (30%)
(define-constant QUORUM-PERCENTAGE u30)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var initiative-counter uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var total-token-supply uint u0)
(define-data-var min-proposal-threshold uint u1000000) ;; 1M tokens to create proposal

;; data maps

;; Track authorized oracles for impact metrics
(define-map authorized-oracles principal bool)

;; Green initiatives registry
(define-map initiatives
  uint
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    funding-goal: uint,
    funding-received: uint,
    impact-score: uint,
    carbon-offset: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Proposals for governance decisions
(define-map proposals
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    proposal-type: uint,
    target-initiative: uint,
    funding-amount: uint,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    is-executed: bool,
    is-active: bool
  }
)

;; Track individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  { amount: uint, vote-for: bool }
)

;; Member participation tracking
(define-map members
  principal
  {
    total-votes-cast: uint,
    proposals-created: uint,
    joined-at: uint
  }
)

;; Oracle-fed impact metrics per initiative
(define-map impact-metrics
  uint
  {
    carbon-reduction-tons: uint,
    trees-planted: uint,
    water-saved-liters: uint,
    biodiversity-score: uint,
    last-updated: uint,
    oracle: principal
  }
)

;; Funding allocations per initiative
(define-map funding-allocations
  { initiative-id: uint, funder: principal }
  uint
)

;; public functions

;; Initialize member and mint governance tokens
(define-public (join-dao (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (try! (ft-mint? eco-token amount tx-sender))
    (var-set total-token-supply (+ (var-get total-token-supply) amount))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (map-set members tx-sender {
      total-votes-cast: u0,
      proposals-created: u0,
      joined-at: stacks-block-height
    })
    (ok amount)
  )
)

;; Create a new green initiative
(define-public (create-initiative
    (name (string-ascii 100))
    (description (string-ascii 500))
    (funding-goal uint))
  (let
    (
      (initiative-id (+ (var-get initiative-counter) u1))
    )
    (asserts! (> funding-goal u0) ERR-INVALID-AMOUNT)
    (map-set initiatives initiative-id {
      name: name,
      description: description,
      creator: tx-sender,
      funding-goal: funding-goal,
      funding-received: u0,
      impact-score: u0,
      carbon-offset: u0,
      is-active: true,
      created-at: stacks-block-height
    })
    (var-set initiative-counter initiative-id)
    (ok initiative-id)
  )
)

;; Create a proposal for funding or governance decisions
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
    (target-initiative uint)
    (funding-amount uint))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (proposer-balance (ft-get-balance eco-token tx-sender))
    )
    ;; Verify proposer has minimum token threshold
    (asserts! (>= proposer-balance (var-get min-proposal-threshold)) ERR-INSUFFICIENT-TOKENS)
    ;; Verify valid proposal type
    (asserts! (or (is-eq proposal-type PROPOSAL-TYPE-FUNDING)
                  (or (is-eq proposal-type PROPOSAL-TYPE-INITIATIVE)
                      (is-eq proposal-type PROPOSAL-TYPE-GOVERNANCE)))
              ERR-INVALID-PROPOSAL-TYPE)
    ;; If funding proposal, verify initiative exists
    (asserts! (or (is-eq proposal-type PROPOSAL-TYPE-GOVERNANCE)
                  (is-some (map-get? initiatives target-initiative)))
              ERR-INITIATIVE-NOT-FOUND)

    (map-set proposals proposal-id {
      title: title,
      description: description,
      proposer: tx-sender,
      proposal-type: proposal-type,
      target-initiative: target-initiative,
      funding-amount: funding-amount,
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height VOTING-PERIOD),
      votes-for: u0,
      votes-against: u0,
      is-executed: false,
      is-active: true
    })

    ;; Update member stats
    (match (map-get? members tx-sender)
      member (map-set members tx-sender (merge member {
        proposals-created: (+ (get proposals-created member) u1)
      }))
      true
    )

    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Cast vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool) (amount uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (voter-balance (ft-get-balance eco-token tx-sender))
    )
    ;; Verify proposal is active
    (asserts! (get is-active proposal) ERR-PROPOSAL-NOT-ACTIVE)
    ;; Verify voting period hasn't ended
    (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
    ;; Verify voter has enough tokens
    (asserts! (>= voter-balance amount) ERR-INSUFFICIENT-TOKENS)
    ;; Verify not already voted
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { amount: amount, vote-for: vote-for }
    )

    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals proposal-id (merge proposal {
        votes-for: (+ (get votes-for proposal) amount)
      }))
      (map-set proposals proposal-id (merge proposal {
        votes-against: (+ (get votes-against proposal) amount)
      }))
    )

    ;; Update member stats
    (match (map-get? members tx-sender)
      member (map-set members tx-sender (merge member {
        total-votes-cast: (+ (get total-votes-cast member) u1)
      }))
      true
    )

    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (quorum-threshold (/ (* (var-get total-token-supply) QUORUM-PERCENTAGE) u100))
    )
    ;; Verify voting period has ended
    (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-STILL-ACTIVE)
    ;; Verify not already executed
    (asserts! (not (get is-executed proposal)) ERR-ALREADY-EXECUTED)
    ;; Verify quorum met
    (asserts! (>= total-votes quorum-threshold) ERR-QUORUM-NOT-MET)
    ;; Verify proposal passed (more votes for than against)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR-PROPOSAL-NOT-ACTIVE)

    ;; Execute based on proposal type
    (if (is-eq (get proposal-type proposal) PROPOSAL-TYPE-FUNDING)
      (execute-funding-proposal proposal-id proposal)
      (ok true)
    )
  )
)

;; Oracle function to update impact metrics
(define-public (update-impact-metrics
    (initiative-id uint)
    (carbon-reduction uint)
    (trees uint)
    (water uint)
    (biodiversity uint))
  (begin
    ;; Verify caller is authorized oracle
    (asserts! (default-to false (map-get? authorized-oracles tx-sender)) ERR-ORACLE-NOT-AUTHORIZED)
    ;; Verify initiative exists
    (asserts! (is-some (map-get? initiatives initiative-id)) ERR-INITIATIVE-NOT-FOUND)

    (map-set impact-metrics initiative-id {
      carbon-reduction-tons: carbon-reduction,
      trees-planted: trees,
      water-saved-liters: water,
      biodiversity-score: biodiversity,
      last-updated: stacks-block-height,
      oracle: tx-sender
    })

    ;; Update initiative impact score (weighted average)
    (match (map-get? initiatives initiative-id)
      initiative (begin
        (map-set initiatives initiative-id (merge initiative {
          impact-score: (calculate-impact-score carbon-reduction trees water biodiversity),
          carbon-offset: carbon-reduction
        }))
        (ok true)
      )
      ERR-INITIATIVE-NOT-FOUND
    )
  )
)

;; Direct funding contribution to an initiative
(define-public (fund-initiative (initiative-id uint) (amount uint))
  (let
    (
      (initiative (unwrap! (map-get? initiatives initiative-id) ERR-INITIATIVE-NOT-FOUND))
      (current-allocation (default-to u0 (map-get? funding-allocations { initiative-id: initiative-id, funder: tx-sender })))
    )
    (asserts! (get is-active initiative) ERR-INITIATIVE-NOT-FOUND)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update funding allocation
    (map-set funding-allocations
      { initiative-id: initiative-id, funder: tx-sender }
      (+ current-allocation amount)
    )

    ;; Update initiative funding received
    (map-set initiatives initiative-id (merge initiative {
      funding-received: (+ (get funding-received initiative) amount)
    }))

    (ok true)
  )
)

;; Admin function to authorize oracle
(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-oracles oracle true)
    (ok true)
  )
)

;; Admin function to revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-oracles oracle false)
    (ok true)
  )
)

;; Admin function to update minimum proposal threshold
(define-public (set-proposal-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set min-proposal-threshold new-threshold)
    (ok true)
  )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get initiative details
(define-read-only (get-initiative (initiative-id uint))
  (map-get? initiatives initiative-id)
)

;; Get impact metrics for an initiative
(define-read-only (get-impact-metrics (initiative-id uint))
  (map-get? impact-metrics initiative-id)
)

;; Get member details
(define-read-only (get-member (member-address principal))
  (map-get? members member-address)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get funding allocation
(define-read-only (get-funding-allocation (initiative-id uint) (funder principal))
  (map-get? funding-allocations { initiative-id: initiative-id, funder: funder })
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

;; Get total proposals count
(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

;; Get total initiatives count
(define-read-only (get-initiative-count)
  (var-get initiative-counter)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

;; Get total token supply
(define-read-only (get-total-supply)
  (var-get total-token-supply)
)

;; Get token balance for an address
(define-read-only (get-token-balance (owner principal))
  (ft-get-balance eco-token owner)
)

;; Check if proposal is active and within voting period
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and (get is-active proposal)
                  (<= stacks-block-height (get end-block proposal)))
    false
  )
)

;; Calculate voting power percentage
(define-read-only (get-voting-power (voter principal))
  (let
    (
      (voter-balance (ft-get-balance eco-token voter))
      (total-supply (var-get total-token-supply))
    )
    (if (> total-supply u0)
      (/ (* voter-balance u10000) total-supply) ;; Returns basis points (100 = 1%)
      u0
    )
  )
)

;; private functions

;; Calculate weighted impact score
(define-private (calculate-impact-score
    (carbon uint)
    (trees uint)
    (water uint)
    (biodiversity uint))
  ;; Weighted formula: carbon (40%) + trees (25%) + water (20%) + biodiversity (15%)
  (+ (+ (+ (/ (* carbon u40) u100)
           (/ (* trees u25) u100))
        (/ (* water u20) u100))
     (/ (* biodiversity u15) u100))
)

;; Execute funding proposal - transfer funds to initiative
(define-private (execute-funding-proposal (proposal-id uint) (proposal {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    proposal-type: uint,
    target-initiative: uint,
    funding-amount: uint,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    is-executed: bool,
    is-active: bool
  }))
  (let
    (
      (initiative-id (get target-initiative proposal))
      (amount (get funding-amount proposal))
      (initiative (unwrap! (map-get? initiatives initiative-id) ERR-INITIATIVE-NOT-FOUND))
    )
    ;; Verify treasury has enough funds
    (asserts! (>= (var-get treasury-balance) amount) ERR-INSUFFICIENT-TOKENS)

    ;; Update initiative funding
    (map-set initiatives initiative-id (merge initiative {
      funding-received: (+ (get funding-received initiative) amount)
    }))

    ;; Update treasury balance
    (var-set treasury-balance (- (var-get treasury-balance) amount))

    ;; Mark proposal as executed
    (map-set proposals proposal-id (merge proposal {
      is-executed: true,
      is-active: false
    }))

    (ok true)
  )
)
