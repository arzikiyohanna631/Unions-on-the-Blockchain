(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ALREADY_MEMBER (err u101))
(define-constant ERR_NOT_MEMBER (err u102))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u103))
(define-constant ERR_VOTING_ENDED (err u104))
(define-constant ERR_VOTING_ACTIVE (err u105))
(define-constant ERR_ALREADY_VOTED (err u106))
(define-constant ERR_INSUFFICIENT_DUES (err u107))
(define-constant ERR_INVALID_AMOUNT (err u108))

(define-constant ERR_TREASURY_FROZEN (err u109))
(define-constant ERR_FREEZE_NOT_ACTIVE (err u110))
(define-constant ERR_FREEZE_VOTING_ACTIVE (err u111))

(define-constant ERR_STRIKE_NOT_AUTHORIZED (err u112))
(define-constant ERR_STRIKE_ALREADY_ACTIVE (err u113))
(define-constant ERR_NOT_STRIKING (err u114))
(define-constant ERR_INSUFFICIENT_STRIKE_FUNDS (err u115))

(define-constant ERR_SKILL_EXISTS (err u116))
(define-constant ERR_JOB_NOT_FOUND (err u117))
(define-constant ERR_ALREADY_APPLIED (err u118))
(define-constant ERR_INVALID_SKILL (err u119))

(define-constant ERR_CANNOT_DELEGATE_TO_SELF (err u120))
(define-constant ERR_DELEGATION_LOOP (err u121))
(define-constant ERR_NO_DELEGATION (err u122))

(define-map delegations principal principal)
(define-map delegation-power principal uint)

(define-data-var job-counter uint u0)

(define-data-var strike-authorized bool false)
(define-data-var strike-start-block uint u0)
(define-data-var strike-duration uint u0)
(define-data-var strike-fund-total uint u0)
(define-data-var strike-authorization-votes-yes uint u0)
(define-data-var strike-authorization-votes-no uint u0)
(define-data-var strike-voting-end uint u0)

(define-data-var treasury-frozen bool false)
(define-data-var freeze-activated-at uint u0)
(define-data-var freeze-voting-end uint u0)
(define-data-var freeze-votes-confirm uint u0)
(define-data-var freeze-votes-lift uint u0)

(define-data-var union-name (string-ascii 50) "")
(define-data-var membership-fee uint u1000000)
(define-data-var proposal-counter uint u0)
(define-data-var union-treasury uint u0)

(define-map members principal 
  {
    joined-at: uint,
    dues-paid: uint,
    active: bool
  }
)

(define-map proposals uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    created-at: uint,
    voting-end: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    proposal-type: (string-ascii 20)
  }
)

(define-map votes {proposal-id: uint, voter: principal} bool)

(define-map union-officers principal (string-ascii 20))

(define-public (initialize-union (name (string-ascii 50)) (fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set union-name name)
    (var-set membership-fee fee)
    (map-set union-officers tx-sender "president")
    (map-set members tx-sender {
      joined-at: stacks-block-height,
      dues-paid: u0,
      active: true
    })
    (ok true)
  )
)

(define-public (join-union)
  (let ((current-fee (var-get membership-fee)))
    (asserts! (is-none (map-get? members tx-sender)) ERR_ALREADY_MEMBER)
    (try! (stx-transfer? current-fee tx-sender (as-contract tx-sender)))
    (var-set union-treasury (+ (var-get union-treasury) current-fee))
    (map-set members tx-sender {
      joined-at: stacks-block-height,
      dues-paid: current-fee,
      active: true
    })
    (ok true)
  )
)

(define-public (pay-dues (amount uint))
  (let ((member-data (unwrap! (map-get? members tx-sender) ERR_NOT_MEMBER)))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set union-treasury (+ (var-get union-treasury) amount))
    (map-set members tx-sender (merge member-data {
      dues-paid: (+ (get dues-paid member-data) amount)
    }))
    (ok true)
  )
)

(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (voting-duration uint) (prop-type (string-ascii 20)))
  (let ((proposal-id (+ (var-get proposal-counter) u1)))
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (map-set proposals proposal-id {
      title: title,
      description: description,
      proposer: tx-sender,
      created-at: stacks-block-height,
      voting-end: (+ stacks-block-height voting-duration),
      yes-votes: u0,
      no-votes: u0,
      executed: false,
      proposal-type: prop-type
    })
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        (vote-key {proposal-id: proposal-id, voter: tx-sender}))
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (get voting-end proposal)) ERR_VOTING_ENDED)
    (asserts! (is-none (map-get? votes vote-key)) ERR_ALREADY_VOTED)
    (map-set votes vote-key vote-yes)
    (if vote-yes
      (map-set proposals proposal-id (merge proposal {
        yes-votes: (+ (get yes-votes proposal) u1)
      }))
      (map-set proposals proposal-id (merge proposal {
        no-votes: (+ (get no-votes proposal) u1)
      }))
    )
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND)))
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (> stacks-block-height (get voting-end proposal)) ERR_VOTING_ACTIVE)
    (asserts! (not (get executed proposal)) ERR_VOTING_ENDED)
    (asserts! (> (get yes-votes proposal) (get no-votes proposal)) ERR_NOT_AUTHORIZED)
    (map-set proposals proposal-id (merge proposal {executed: true}))
    (ok true)
  )
)

(define-public (appoint-officer (member principal) (position (string-ascii 20)))
  (begin
    (asserts! (is-some (map-get? union-officers tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? members member)) ERR_NOT_MEMBER)
    (map-set union-officers member position)
    (ok true)
  )
)

(define-public (remove-member (member principal))
  (let ((member-data (unwrap! (map-get? members member) ERR_NOT_MEMBER)))
    (asserts! (is-some (map-get? union-officers tx-sender)) ERR_NOT_AUTHORIZED)
    (map-set members member (merge member-data {active: false}))
    (ok true)
  )
)

(define-public (distribute-funds (recipient principal) (amount uint))
  (begin
    (asserts! (is-some (map-get? union-officers tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (<= amount (var-get union-treasury)) ERR_INSUFFICIENT_DUES)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set union-treasury (- (var-get union-treasury) amount))
    (ok true)
  )
)

(define-read-only (get-union-info)
  {
    name: (var-get union-name),
    membership-fee: (var-get membership-fee),
    treasury: (var-get union-treasury),
    total-proposals: (var-get proposal-counter)
  }
)

(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-officer-position (officer principal))
  (map-get? union-officers officer)
)

(define-read-only (is-member (address principal))
  (match (map-get? members address)
    member-data (get active member-data)
    false
  )
)

(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal {
      proposal-id: proposal-id,
      yes-votes: (get yes-votes proposal),
      no-votes: (get no-votes proposal),
      total-votes: (+ (get yes-votes proposal) (get no-votes proposal)),
      passed: (> (get yes-votes proposal) (get no-votes proposal)),
      voting-ended: (> stacks-block-height (get voting-end proposal))
    }
    {
      proposal-id: u0,
      yes-votes: u0,
      no-votes: u0,
      total-votes: u0,
      passed: false,
      voting-ended: false
    }
  )
)

(define-map member-reputation principal
  {
    proposals-created: uint,
    votes-cast: uint,
    dues-payments: uint,
    reputation-score: uint,
    last-activity: uint
  }
)

(define-map reputation-leaderboard uint principal)
(define-data-var leaderboard-size uint u0)

(define-public (update-reputation-on-proposal (member principal))
  (let ((current-rep (default-to {proposals-created: u0, votes-cast: u0, dues-payments: u0, reputation-score: u0, last-activity: u0} (map-get? member-reputation member))))
    (let ((new-proposals (+ (get proposals-created current-rep) u1))
          (new-score (+ (get reputation-score current-rep) u10)))
      (map-set member-reputation member (merge current-rep {
        proposals-created: new-proposals,
        reputation-score: new-score,
        last-activity: stacks-block-height
      }))
      (unwrap! (update-leaderboard member new-score) (err u200))
      (ok true)
   )
  )
)

(define-public (update-reputation-on-vote (member principal))
  (let ((current-rep (default-to {proposals-created: u0, votes-cast: u0, dues-payments: u0, reputation-score: u0, last-activity: u0} (map-get? member-reputation member))))
    (let ((new-votes (+ (get votes-cast current-rep) u1))
          (new-score (+ (get reputation-score current-rep) u3)))
      (map-set member-reputation member (merge current-rep {
        votes-cast: new-votes,
        reputation-score: new-score,
        last-activity: stacks-block-height
      }))
      (unwrap! (update-leaderboard member new-score) (err u200))
      (ok true)
    )
  )
)

(define-public (update-reputation-on-dues (member principal))
  (let ((current-rep (default-to {proposals-created: u0, votes-cast: u0, dues-payments: u0, reputation-score: u0, last-activity: u0} (map-get? member-reputation member))))
    (let ((new-payments (+ (get dues-payments current-rep) u1))
          (new-score (+ (get reputation-score current-rep) u5)))
      (map-set member-reputation member (merge current-rep {
        dues-payments: new-payments,
        reputation-score: new-score,
        last-activity: stacks-block-height
      }))
      (unwrap! (update-leaderboard member new-score) (err u200))
      (ok true)
    )
  )
)

(define-private (update-leaderboard (member principal) (score uint))
  (let ((current-size (var-get leaderboard-size)))
    (if (< current-size u10)
      (begin
        (map-set reputation-leaderboard current-size member)
        (var-set leaderboard-size (+ current-size u1))
        (ok true)
      )
      (ok true)
    )
  )
)

(define-read-only (get-member-reputation (member principal))
  (map-get? member-reputation member)
)

(define-read-only (get-top-members)
  (let ((size (var-get leaderboard-size)))
    {
      top-1: (map-get? reputation-leaderboard u0),
      top-2: (map-get? reputation-leaderboard u1),
      top-3: (map-get? reputation-leaderboard u2),
      total-tracked: size
    }
  )
)

(define-read-only (is-high-reputation (member principal))
  (match (map-get? member-reputation member)
    rep-data (>= (get reputation-score rep-data) u50)
    false
  )
)


(define-map freeze-voters principal bool)

(define-public (activate-emergency-freeze)
  (begin
    (asserts! (is-some (map-get? union-officers tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (not (var-get treasury-frozen)) ERR_TREASURY_FROZEN)
    (var-set treasury-frozen true)
    (var-set freeze-activated-at stacks-block-height)
    (var-set freeze-voting-end (+ stacks-block-height u144))
    (var-set freeze-votes-confirm u0)
    (var-set freeze-votes-lift u0)
    (ok true)
  )
)

(define-public (vote-freeze-resolution (confirm-freeze bool))
  (let ((voting-end (var-get freeze-voting-end)))
    (asserts! (var-get treasury-frozen) ERR_FREEZE_NOT_ACTIVE)
    (asserts! (<= stacks-block-height voting-end) ERR_VOTING_ENDED)
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (is-none (map-get? freeze-voters tx-sender)) ERR_ALREADY_VOTED)
    (map-set freeze-voters tx-sender confirm-freeze)
    (if confirm-freeze
      (var-set freeze-votes-confirm (+ (var-get freeze-votes-confirm) u1))
      (var-set freeze-votes-lift (+ (var-get freeze-votes-lift) u1))
    )
    (ok true)
  )
)

(define-public (resolve-emergency-freeze)
  (let ((voting-end (var-get freeze-voting-end))
        (confirm-votes (var-get freeze-votes-confirm))
        (lift-votes (var-get freeze-votes-lift)))
    (asserts! (var-get treasury-frozen) ERR_FREEZE_NOT_ACTIVE)
    (asserts! (> stacks-block-height voting-end) ERR_FREEZE_VOTING_ACTIVE)
    (if (> lift-votes confirm-votes)
      (begin
        (var-set treasury-frozen false)
        (map-delete freeze-voters tx-sender)
        (ok "freeze-lifted")
      )
      (ok "freeze-confirmed")
    )
  )
)

(define-public (distribute-funds-with-freeze-check (recipient principal) (amount uint))
  (begin
    (asserts! (not (var-get treasury-frozen)) ERR_TREASURY_FROZEN)
    (asserts! (is-some (map-get? union-officers tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (<= amount (var-get union-treasury)) ERR_INSUFFICIENT_DUES)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set union-treasury (- (var-get union-treasury) amount))
    (ok true)
  )
)

(define-read-only (get-freeze-status)
  {
    frozen: (var-get treasury-frozen),
    activated-at: (var-get freeze-activated-at),
    voting-end: (var-get freeze-voting-end),
    confirm-votes: (var-get freeze-votes-confirm),
    lift-votes: (var-get freeze-votes-lift),
    voting-active: (and (var-get treasury-frozen) (<= stacks-block-height (var-get freeze-voting-end)))
  }
)


(define-map strike-fund-contributions principal uint)
(define-map strike-participants principal bool)
(define-map strike-authorization-voters principal bool)

(define-public (propose-strike-authorization (duration uint) (voting-period uint))
  (begin
    (asserts! (is-some (map-get? union-officers tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (not (var-get strike-authorized)) ERR_STRIKE_ALREADY_ACTIVE)
    (var-set strike-duration duration)
    (var-set strike-voting-end (+ stacks-block-height voting-period))
    (var-set strike-authorization-votes-yes u0)
    (var-set strike-authorization-votes-no u0)
    (ok true)
  )
)

(define-public (vote-strike-authorization (support bool))
  (begin
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (var-get strike-voting-end)) ERR_VOTING_ENDED)
    (asserts! (is-none (map-get? strike-authorization-voters tx-sender)) ERR_ALREADY_VOTED)
    (map-set strike-authorization-voters tx-sender support)
    (if support
      (var-set strike-authorization-votes-yes (+ (var-get strike-authorization-votes-yes) u1))
      (var-set strike-authorization-votes-no (+ (var-get strike-authorization-votes-no) u1))
    )
    (ok true)
  )
)

(define-public (authorize-strike)
  (begin
    (asserts! (is-some (map-get? union-officers tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (> stacks-block-height (var-get strike-voting-end)) ERR_VOTING_ACTIVE)
    (asserts! (> (var-get strike-authorization-votes-yes) (var-get strike-authorization-votes-no)) ERR_NOT_AUTHORIZED)
    (var-set strike-authorized true)
    (var-set strike-start-block stacks-block-height)
    (ok true)
  )
)

(define-public (contribute-to-strike-fund (amount uint))
  (let ((current-contribution (default-to u0 (map-get? strike-fund-contributions tx-sender))))
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set strike-fund-contributions tx-sender (+ current-contribution amount))
    (var-set strike-fund-total (+ (var-get strike-fund-total) amount))
    (ok true)
  )
)

(define-public (join-strike)
  (begin
    (asserts! (var-get strike-authorized) ERR_STRIKE_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (+ (var-get strike-start-block) (var-get strike-duration))) ERR_VOTING_ENDED)
    (map-set strike-participants tx-sender true)
    (ok true)
  )
)

(define-public (distribute-strike-support (recipient principal) (amount uint))
  (begin
    (asserts! (var-get strike-authorized) ERR_STRIKE_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? union-officers tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? strike-participants recipient)) ERR_NOT_STRIKING)
    (asserts! (<= amount (var-get strike-fund-total)) ERR_INSUFFICIENT_STRIKE_FUNDS)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set strike-fund-total (- (var-get strike-fund-total) amount))
    (ok true)
  )
)

(define-read-only (get-strike-status)
  {
    authorized: (var-get strike-authorized),
    start-block: (var-get strike-start-block),
    duration: (var-get strike-duration),
    fund-total: (var-get strike-fund-total),
    voting-end: (var-get strike-voting-end),
    yes-votes: (var-get strike-authorization-votes-yes),
    no-votes: (var-get strike-authorization-votes-no)
  }
)


(define-map member-skills {member: principal, skill-id: uint}
  {
    skill-name: (string-ascii 50),
    proficiency: (string-ascii 20),
    certified: bool,
    registered-at: uint
  }
)

(define-map skill-count principal uint)

(define-map job-postings uint
  {
    title: (string-ascii 100),
    description: (string-ascii 300),
    required-skills: (string-ascii 200),
    posted-by: principal,
    posted-at: uint,
    expires-at: uint,
    compensation: uint,
    filled: bool
  }
)

(define-map job-applications {job-id: uint, applicant: principal}
  {
    applied-at: uint,
    skills-matched: (string-ascii 200),
    status: (string-ascii 20)
  }
)

(define-public (register-skill (skill-name (string-ascii 50)) (proficiency (string-ascii 20)) (certified bool))
  (let ((member-skill-count (default-to u0 (map-get? skill-count tx-sender))))
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (> (len skill-name) u0) ERR_INVALID_SKILL)
    (map-set member-skills {member: tx-sender, skill-id: member-skill-count}
      {
        skill-name: skill-name,
        proficiency: proficiency,
        certified: certified,
        registered-at: stacks-block-height
      }
    )
    (map-set skill-count tx-sender (+ member-skill-count u1))
    (ok member-skill-count)
  )
)

(define-public (post-job (title (string-ascii 100)) (description (string-ascii 300)) (skills (string-ascii 200)) (duration uint) (compensation uint))
  (let ((job-id (+ (var-get job-counter) u1)))
    (asserts! (is-some (map-get? union-officers tx-sender)) ERR_NOT_AUTHORIZED)
    (map-set job-postings job-id
      {
        title: title,
        description: description,
        required-skills: skills,
        posted-by: tx-sender,
        posted-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration),
        compensation: compensation,
        filled: false
      }
    )
    (var-set job-counter job-id)
    (ok job-id)
  )
)

(define-public (apply-to-job (job-id uint) (skills-matched (string-ascii 200)))
  (let ((job (unwrap! (map-get? job-postings job-id) ERR_JOB_NOT_FOUND))
        (app-key {job-id: job-id, applicant: tx-sender}))
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (get expires-at job)) ERR_VOTING_ENDED)
    (asserts! (not (get filled job)) ERR_VOTING_ENDED)
    (asserts! (is-none (map-get? job-applications app-key)) ERR_ALREADY_APPLIED)
    (map-set job-applications app-key
      {
        applied-at: stacks-block-height,
        skills-matched: skills-matched,
        status: "pending"
      }
    )
    (ok true)
  )
)

(define-public (mark-job-filled (job-id uint))
  (let ((job (unwrap! (map-get? job-postings job-id) ERR_JOB_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get posted-by job)) ERR_NOT_AUTHORIZED)
    (map-set job-postings job-id (merge job {filled: true}))
    (ok true)
  )
)

(define-read-only (get-member-skills (member principal) (skill-id uint))
  (map-get? member-skills {member: member, skill-id: skill-id})
)

(define-read-only (get-member-skill-count (member principal))
  (default-to u0 (map-get? skill-count member))
)

(define-read-only (get-job-posting (job-id uint))
  (map-get? job-postings job-id)
)

(define-read-only (get-job-application (job-id uint) (applicant principal))
  (map-get? job-applications {job-id: job-id, applicant: applicant})
)

(define-read-only (get-active-jobs-count)
  (var-get job-counter)
)

(define-public (delegate-voting-power (delegate principal))
  (begin
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (is-some (map-get? members delegate)) ERR_NOT_MEMBER)
    (asserts! (not (is-eq tx-sender delegate)) ERR_CANNOT_DELEGATE_TO_SELF)
    (asserts! (is-none (map-get? delegations delegate)) ERR_DELEGATION_LOOP)
    (match (map-get? delegations tx-sender)
      old-delegate
        (let ((old-power (default-to u1 (map-get? delegation-power old-delegate))))
          (map-set delegation-power old-delegate (- old-power u1))
          true
        )
      true
    )
    (let ((current-power (default-to u1 (map-get? delegation-power delegate))))
      (map-set delegations tx-sender delegate)
      (map-set delegation-power delegate (+ current-power u1))
      (ok true)
    )
  )
)

(define-public (revoke-delegation)
  (let ((delegate (unwrap! (map-get? delegations tx-sender) ERR_NO_DELEGATION)))
    (let ((current-power (default-to u1 (map-get? delegation-power delegate))))
      (map-delete delegations tx-sender)
      (map-set delegation-power delegate (- current-power u1))
      (ok true)
    )
  )
)

(define-public (vote-on-proposal-delegated (proposal-id uint) (vote-yes bool))
  (let (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (vote-key {proposal-id: proposal-id, voter: tx-sender})
      (vote-weight (+ u1 (default-to u0 (map-get? delegation-power tx-sender))))
    )
    (asserts! (is-some (map-get? members tx-sender)) ERR_NOT_MEMBER)
    (asserts! (<= stacks-block-height (get voting-end proposal)) ERR_VOTING_ENDED)
    (asserts! (is-none (map-get? votes vote-key)) ERR_ALREADY_VOTED)
    (map-set votes vote-key vote-yes)
    (if vote-yes
      (map-set proposals proposal-id (merge proposal {
        yes-votes: (+ (get yes-votes proposal) vote-weight)
      }))
      (map-set proposals proposal-id (merge proposal {
        no-votes: (+ (get no-votes proposal) vote-weight)
      }))
    )
    (ok vote-weight)
  )
)

(define-read-only (get-delegate (member principal))
  (map-get? delegations member)
)

(define-read-only (get-voting-power (member principal))
  (+ u1 (default-to u0 (map-get? delegation-power member)))
)

(define-read-only (count-delegators (delegate principal))
  (default-to u0 (map-get? delegation-power delegate))
)