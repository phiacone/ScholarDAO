;; title: ScholarDAO
;; version: 1.0.0
;; summary: Merit-based scholarship voting platform for educational awards
;; description: A transparent evaluation system with token-locked fund distribution to qualified students

;; traits
;;

;; token definitions
(define-fungible-token scholar-token)

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_VOTING_CLOSED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_INSUFFICIENT_TOKENS (err u106))
(define-constant ERR_NOT_ELIGIBLE (err u107))
(define-constant ERR_SCHOLARSHIP_NOT_APPROVED (err u108))
(define-constant ERR_ALREADY_CLAIMED (err u109))
(define-constant ERR_INSUFFICIENT_FUNDS (err u110))

;; Minimum tokens required to vote
(define-constant MIN_VOTING_TOKENS u100)

;; Voting period in blocks (approximately 7 days at 10 min/block)
(define-constant VOTING_PERIOD u1008)

;; data vars
(define-data-var next-scholarship-id uint u1)
(define-data-var next-application-id uint u1)
(define-data-var treasury-balance uint u0)
(define-data-var total-tokens-minted uint u0)

;; data maps

;; Scholarship program details
(define-map scholarships
  { scholarship-id: uint }
  {
    name: (string-ascii 64),
    description: (string-ascii 256),
    amount: uint,
    creator: principal,
    voting-start: uint,
    voting-end: uint,
    is-active: bool,
    total-votes: uint
  }
)

;; Student applications for scholarships
(define-map applications
  { application-id: uint }
  {
    scholarship-id: uint,
    applicant: principal,
    merit-score: uint,
    description: (string-ascii 256),
    votes-for: uint,
    votes-against: uint,
    is-approved: bool,
    is-claimed: bool
  }
)

;; Track applications by scholarship
(define-map scholarship-applications
  { scholarship-id: uint, applicant: principal }
  { application-id: uint }
)

;; Track voter participation to prevent double voting
(define-map voter-records
  { application-id: uint, voter: principal }
  { voted: bool, vote-amount: uint }
)

;; Token balances locked for voting power
(define-map locked-tokens
  { owner: principal }
  { amount: uint }
)

;; Registered students eligible for scholarships
(define-map registered-students
  { student: principal }
  {
    is-verified: bool,
    total-scholarships-received: uint,
    registration-block: uint
  }
)

;; DAO members with voting rights
(define-map dao-members
  { member: principal }
  {
    is-active: bool,
    voting-power: uint,
    joined-block: uint
  }
)

;; public functions

;; Mint governance tokens (only contract owner)
(define-public (mint-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (ft-mint? scholar-token amount recipient))
    (var-set total-tokens-minted (+ (var-get total-tokens-minted) amount))
    (ok amount)
  )
)

;; Lock tokens to gain voting power
(define-public (lock-tokens (amount uint))
  (let
    (
      (current-balance (ft-get-balance scholar-token tx-sender))
      (current-locked (default-to { amount: u0 } (map-get? locked-tokens { owner: tx-sender })))
    )
    (asserts! (>= current-balance amount) ERR_INSUFFICIENT_TOKENS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (ft-burn? scholar-token amount tx-sender))
    (map-set locked-tokens
      { owner: tx-sender }
      { amount: (+ (get amount current-locked) amount) }
    )
    (ok amount)
  )
)

;; Unlock tokens (withdraw voting power)
(define-public (unlock-tokens (amount uint))
  (let
    (
      (current-locked (default-to { amount: u0 } (map-get? locked-tokens { owner: tx-sender })))
    )
    (asserts! (>= (get amount current-locked) amount) ERR_INSUFFICIENT_TOKENS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (ft-mint? scholar-token amount tx-sender))
    (map-set locked-tokens
      { owner: tx-sender }
      { amount: (- (get amount current-locked) amount) }
    )
    (ok amount)
  )
)

;; Register as a DAO member
(define-public (register-dao-member)
  (let
    (
      (locked-amount (get amount (default-to { amount: u0 } (map-get? locked-tokens { owner: tx-sender }))))
    )
    (asserts! (>= locked-amount MIN_VOTING_TOKENS) ERR_INSUFFICIENT_TOKENS)
    (map-set dao-members
      { member: tx-sender }
      {
        is-active: true,
        voting-power: locked-amount,
        joined-block: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Register as a student (can be verified by owner later)
(define-public (register-student)
  (begin
    (asserts! (is-none (map-get? registered-students { student: tx-sender })) ERR_ALREADY_EXISTS)
    (map-set registered-students
      { student: tx-sender }
      {
        is-verified: false,
        total-scholarships-received: u0,
        registration-block: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Verify a student (only contract owner)
(define-public (verify-student (student principal))
  (let
    (
      (student-data (unwrap! (map-get? registered-students { student: student }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set registered-students
      { student: student }
      (merge student-data { is-verified: true })
    )
    (ok true)
  )
)

;; Fund the treasury (anyone can contribute)
(define-public (fund-treasury (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok amount)
  )
)

;; Create a new scholarship program
(define-public (create-scholarship (name (string-ascii 64)) (description (string-ascii 256)) (amount uint))
  (let
    (
      (scholarship-id (var-get next-scholarship-id))
      (member-data (map-get? dao-members { member: tx-sender }))
    )
    (asserts! (is-some member-data) ERR_UNAUTHORIZED)
    (asserts! (get is-active (unwrap-panic member-data)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (var-get treasury-balance)) ERR_INSUFFICIENT_FUNDS)

    (map-set scholarships
      { scholarship-id: scholarship-id }
      {
        name: name,
        description: description,
        amount: amount,
        creator: tx-sender,
        voting-start: stacks-block-height,
        voting-end: (+ stacks-block-height VOTING_PERIOD),
        is-active: true,
        total-votes: u0
      }
    )
    (var-set next-scholarship-id (+ scholarship-id u1))
    (ok scholarship-id)
  )
)

;; Apply for a scholarship (students only)
(define-public (apply-for-scholarship (scholarship-id uint) (merit-score uint) (description (string-ascii 256)))
  (let
    (
      (application-id (var-get next-application-id))
      (scholarship (unwrap! (map-get? scholarships { scholarship-id: scholarship-id }) ERR_NOT_FOUND))
      (student-data (unwrap! (map-get? registered-students { student: tx-sender }) ERR_NOT_ELIGIBLE))
    )
    (asserts! (get is-verified student-data) ERR_NOT_ELIGIBLE)
    (asserts! (get is-active scholarship) ERR_VOTING_CLOSED)
    (asserts! (<= stacks-block-height (get voting-end scholarship)) ERR_VOTING_CLOSED)
    (asserts! (is-none (map-get? scholarship-applications { scholarship-id: scholarship-id, applicant: tx-sender })) ERR_ALREADY_EXISTS)
    (asserts! (<= merit-score u100) ERR_INVALID_AMOUNT)

    (map-set applications
      { application-id: application-id }
      {
        scholarship-id: scholarship-id,
        applicant: tx-sender,
        merit-score: merit-score,
        description: description,
        votes-for: u0,
        votes-against: u0,
        is-approved: false,
        is-claimed: false
      }
    )
    (map-set scholarship-applications
      { scholarship-id: scholarship-id, applicant: tx-sender }
      { application-id: application-id }
    )
    (var-set next-application-id (+ application-id u1))
    (ok application-id)
  )
)

;; Vote on a scholarship application
(define-public (vote-on-application (application-id uint) (vote-for bool))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) ERR_NOT_FOUND))
      (scholarship (unwrap! (map-get? scholarships { scholarship-id: (get scholarship-id application) }) ERR_NOT_FOUND))
      (member-data (unwrap! (map-get? dao-members { member: tx-sender }) ERR_UNAUTHORIZED))
      (locked-amount (get amount (default-to { amount: u0 } (map-get? locked-tokens { owner: tx-sender }))))
      (existing-vote (map-get? voter-records { application-id: application-id, voter: tx-sender }))
    )
    (asserts! (get is-active member-data) ERR_UNAUTHORIZED)
    (asserts! (get is-active scholarship) ERR_VOTING_CLOSED)
    (asserts! (<= stacks-block-height (get voting-end scholarship)) ERR_VOTING_CLOSED)
    (asserts! (>= locked-amount MIN_VOTING_TOKENS) ERR_INSUFFICIENT_TOKENS)
    (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)

    ;; Record the vote
    (map-set voter-records
      { application-id: application-id, voter: tx-sender }
      { voted: true, vote-amount: locked-amount }
    )

    ;; Update application votes
    (if vote-for
      (map-set applications
        { application-id: application-id }
        (merge application { votes-for: (+ (get votes-for application) locked-amount) })
      )
      (map-set applications
        { application-id: application-id }
        (merge application { votes-against: (+ (get votes-against application) locked-amount) })
      )
    )

    ;; Update scholarship total votes
    (map-set scholarships
      { scholarship-id: (get scholarship-id application) }
      (merge scholarship { total-votes: (+ (get total-votes scholarship) locked-amount) })
    )

    (ok true)
  )
)

;; Finalize voting and approve/reject application (can be called by anyone after voting ends)
(define-public (finalize-application (application-id uint))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) ERR_NOT_FOUND))
      (scholarship (unwrap! (map-get? scholarships { scholarship-id: (get scholarship-id application) }) ERR_NOT_FOUND))
      (is-approved (> (get votes-for application) (get votes-against application)))
    )
    (asserts! (> stacks-block-height (get voting-end scholarship)) ERR_VOTING_CLOSED)

    (map-set applications
      { application-id: application-id }
      (merge application { is-approved: is-approved })
    )
    (ok is-approved)
  )
)

;; Claim scholarship funds (approved applicants only)
(define-public (claim-scholarship (application-id uint))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) ERR_NOT_FOUND))
      (scholarship (unwrap! (map-get? scholarships { scholarship-id: (get scholarship-id application) }) ERR_NOT_FOUND))
      (student-data (unwrap! (map-get? registered-students { student: tx-sender }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get applicant application)) ERR_UNAUTHORIZED)
    (asserts! (get is-approved application) ERR_SCHOLARSHIP_NOT_APPROVED)
    (asserts! (not (get is-claimed application)) ERR_ALREADY_CLAIMED)
    (asserts! (>= (var-get treasury-balance) (get amount scholarship)) ERR_INSUFFICIENT_FUNDS)

    ;; Transfer funds to student
    (try! (as-contract (stx-transfer? (get amount scholarship) tx-sender (get applicant application))))

    ;; Update application as claimed
    (map-set applications
      { application-id: application-id }
      (merge application { is-claimed: true })
    )

    ;; Update treasury balance
    (var-set treasury-balance (- (var-get treasury-balance) (get amount scholarship)))

    ;; Update student record
    (map-set registered-students
      { student: tx-sender }
      (merge student-data { total-scholarships-received: (+ (get total-scholarships-received student-data) u1) })
    )

    ;; Deactivate the scholarship
    (map-set scholarships
      { scholarship-id: (get scholarship-id application) }
      (merge scholarship { is-active: false })
    )

    (ok (get amount scholarship))
  )
)

;; Close a scholarship (only creator or owner)
(define-public (close-scholarship (scholarship-id uint))
  (let
    (
      (scholarship (unwrap! (map-get? scholarships { scholarship-id: scholarship-id }) ERR_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-eq tx-sender (get creator scholarship))) ERR_UNAUTHORIZED)
    (map-set scholarships
      { scholarship-id: scholarship-id }
      (merge scholarship { is-active: false })
    )
    (ok true)
  )
)

;; read only functions

;; Get scholarship details
(define-read-only (get-scholarship (scholarship-id uint))
  (map-get? scholarships { scholarship-id: scholarship-id })
)

;; Get application details
(define-read-only (get-application (application-id uint))
  (map-get? applications { application-id: application-id })
)

;; Get student details
(define-read-only (get-student (student principal))
  (map-get? registered-students { student: student })
)

;; Get DAO member details
(define-read-only (get-dao-member (member principal))
  (map-get? dao-members { member: member })
)

;; Get locked token balance
(define-read-only (get-locked-balance (owner principal))
  (default-to { amount: u0 } (map-get? locked-tokens { owner: owner }))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

;; Get total tokens minted
(define-read-only (get-total-tokens-minted)
  (var-get total-tokens-minted)
)

;; Check if user has voted on an application
(define-read-only (has-voted (application-id uint) (voter principal))
  (is-some (map-get? voter-records { application-id: application-id, voter: voter }))
)

;; Get application by scholarship and applicant
(define-read-only (get-application-by-scholarship (scholarship-id uint) (applicant principal))
  (map-get? scholarship-applications { scholarship-id: scholarship-id, applicant: applicant })
)

;; Get current block height (useful for voting period calculations)
(define-read-only (get-current-block)
  stacks-block-height
)

;; Check if voting is active for a scholarship
(define-read-only (is-voting-active (scholarship-id uint))
  (match (map-get? scholarships { scholarship-id: scholarship-id })
    scholarship (and
      (get is-active scholarship)
      (<= stacks-block-height (get voting-end scholarship))
    )
    false
  )
)

;; Get token balance
(define-read-only (get-token-balance (owner principal))
  (ft-get-balance scholar-token owner)
)

;; private functions
;;
