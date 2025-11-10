(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-PROPOSAL-EXPIRED (err u104))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u105))
(define-constant ERR-ALREADY-EXECUTED (err u106))
(define-constant ERR-INSUFFICIENT-FUNDS (err u107))
(define-constant ERR-INVALID-PROPOSAL (err u108))
(define-constant ERR-VOTING-CLOSED (err u109))
(define-constant ERR-CANNOT-DELEGATE-TO-SELF (err u110))
(define-constant ERR-CIRCULAR-DELEGATION (err u111))

(define-constant VOTING-PERIOD u144)
(define-constant MIN-DONATION u1000000)
(define-constant QUORUM-PERCENTAGE u30)

(define-data-var proposal-count uint u0)
(define-data-var total-treasury uint u0)

(define-map donors principal uint)

(define-map proposals
  uint
  {
    proposer: principal,
    recipient: principal,
    amount: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    passed: bool
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool }
)

(define-map delegations principal principal)

(define-public (donate (amount uint))
  (begin
    (asserts! (>= amount MIN-DONATION) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-treasury (+ (var-get total-treasury) amount))
    (match (map-get? donors tx-sender)
      current-amount (map-set donors tx-sender (+ current-amount amount))
      (map-set donors tx-sender amount)
    )
    (ok amount)
  )
)

(define-public (create-proposal 
  (recipient principal)
  (amount uint)
  (title (string-ascii 100))
  (description (string-ascii 500))
)
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height VOTING-PERIOD))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount (var-get total-treasury)) ERR-INSUFFICIENT-FUNDS)
    (asserts! (> (len title) u0) ERR-INVALID-PROPOSAL)
    (asserts! (> (len description) u0) ERR-INVALID-PROPOSAL)
    
    (map-set proposals proposal-id {
      proposer: tx-sender,
      recipient: recipient,
      amount: amount,
      title: title,
      description: description,
      votes-for: u0,
      votes-against: u0,
      start-block: start-block,
      end-block: end-block,
      executed: false,
      passed: false
    })
    
    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

(define-private (get-effective-voting-power (voter principal))
  (let
    (
      (own-stake (default-to u0 (map-get? donors voter)))
      (delegated-power (fold calculate-delegated-power (list voter) u0))
    )
    (+ own-stake delegated-power)
  )
)

(define-private (calculate-delegated-power (delegator principal) (total uint))
  (match (map-get? delegations delegator)
    delegate (if (is-eq delegate tx-sender)
      (+ total (default-to u0 (map-get? donors delegator)))
      total
    )
    total
  )
)

(define-public (delegate-voting-power (delegate principal))
  (begin
    (asserts! (not (is-eq tx-sender delegate)) ERR-CANNOT-DELEGATE-TO-SELF)
    (asserts! (is-none (map-get? delegations delegate)) ERR-CIRCULAR-DELEGATION)
    (asserts! (> (default-to u0 (map-get? donors tx-sender)) u0) ERR-NOT-AUTHORIZED)
    
    (map-set delegations tx-sender delegate)
    (ok true)
  )
)

(define-public (undelegate-voting-power)
  (begin
    (asserts! (is-some (map-get? delegations tx-sender)) ERR-NOT-AUTHORIZED)
    (map-delete delegations tx-sender)
    (ok true)
  )
)

(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (voter-stake (default-to u0 (map-get? donors tx-sender)))
      (effective-power (get-effective-voting-power tx-sender))
      (current-block stacks-block-height)
    )
    (asserts! (> voter-stake u0) ERR-NOT-AUTHORIZED)
    (asserts! (<= current-block (get end-block proposal)) ERR-VOTING-CLOSED)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
    
    (map-set votes { proposal-id: proposal-id, voter: tx-sender } { vote: vote-for })
    
    (if vote-for
      (map-set proposals proposal-id (merge proposal { votes-for: (+ (get votes-for proposal) effective-power) }))
      (map-set proposals proposal-id (merge proposal { votes-against: (+ (get votes-against proposal) effective-power) }))
    )
    
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (current-block stacks-block-height)
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (treasury-amount (var-get total-treasury))
      (required-quorum (/ (* treasury-amount QUORUM-PERCENTAGE) u100))
    )
    (asserts! (> current-block (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
    (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)
    (asserts! (>= total-votes required-quorum) ERR-PROPOSAL-NOT-PASSED)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR-PROPOSAL-NOT-PASSED)
    (asserts! (>= treasury-amount (get amount proposal)) ERR-INSUFFICIENT-FUNDS)
    
    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))
    (var-set total-treasury (- treasury-amount (get amount proposal)))
    
    (map-set proposals proposal-id (merge proposal { executed: true, passed: true }))
    
    (ok true)
  )
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-donor-stake (donor principal))
  (default-to u0 (map-get? donors donor))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-treasury-balance)
  (ok (var-get total-treasury))
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

(define-read-only (get-proposal-status (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (current-block stacks-block-height)
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (treasury-amount (var-get total-treasury))
      (required-quorum (/ (* treasury-amount QUORUM-PERCENTAGE) u100))
    )
    (ok {
      is-active: (<= current-block (get end-block proposal)),
      is-passed: (and 
        (> (get votes-for proposal) (get votes-against proposal))
        (>= total-votes required-quorum)
      ),
      is-executed: (get executed proposal),
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-votes: total-votes,
      required-quorum: required-quorum,
      blocks-remaining: (if (> (get end-block proposal) current-block)
        (- (get end-block proposal) current-block)
        u0
      )
    })
  )
)

(define-read-only (can-execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (current-block stacks-block-height)
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (treasury-amount (var-get total-treasury))
      (required-quorum (/ (* treasury-amount QUORUM-PERCENTAGE) u100))
    )
    (ok (and
      (> current-block (get end-block proposal))
      (not (get executed proposal))
      (>= total-votes required-quorum)
      (> (get votes-for proposal) (get votes-against proposal))
      (>= treasury-amount (get amount proposal))
    ))
  )
)

(define-public (withdraw-donation (amount uint))
  (let
    (
      (donor-stake (default-to u0 (map-get? donors tx-sender)))
      (treasury-amount (var-get total-treasury))
    )
    (asserts! (>= donor-stake amount) ERR-INSUFFICIENT-FUNDS)
    (asserts! (>= treasury-amount amount) ERR-INSUFFICIENT-FUNDS)
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (var-set total-treasury (- treasury-amount amount))
    (map-set donors tx-sender (- donor-stake amount))
    
    (ok amount)
  )
)

(define-read-only (get-delegation (delegator principal))
  (map-get? delegations delegator)
)

(define-read-only (get-voting-power (voter principal))
  (ok (get-effective-voting-power voter))
)
