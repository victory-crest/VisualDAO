;; title: VisualDAO
;; version: 1.0.0
;; summary: Collective visual creation governance platform
;; description: A platform for aesthetic selection and creative initiative awards
;;              featuring portfolio-based evaluation and reputation weighting

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-insufficient-reputation (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-proposal-closed (err u107))

;; Voting and reputation thresholds
(define-constant min-reputation-to-propose u10)
(define-constant min-reputation-to-vote u5)
(define-constant proposal-duration u1440) ;; ~10 days in blocks (assuming 10 min blocks)

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var portfolio-nonce uint u0)

;; data maps
;;

;; User reputation scores
(define-map user-reputation principal uint)

;; Portfolio submissions - users can have multiple pieces in their portfolio
(define-map portfolios
    { portfolio-id: uint }
    {
        creator: principal,
        title: (string-ascii 50),
        description: (string-utf8 500),
        ipfs-hash: (string-ascii 64),
        created-at: uint,
        total-score: uint,
        vote-count: uint
    }
)

;; Track portfolio ownership
(define-map creator-portfolios
    { creator: principal, portfolio-id: uint }
    bool
)

;; Governance proposals for creative initiatives
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 50),
        description: (string-utf8 500),
        portfolio-id: uint, ;; Link to portfolio piece
        award-amount: uint,
        votes-for: uint,
        votes-against: uint,
        weighted-votes-for: uint,
        weighted-votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool
    }
)

;; Track votes on proposals
(define-map proposal-votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; Track portfolio ratings
(define-map portfolio-ratings
    { portfolio-id: uint, rater: principal }
    uint
)

;; public functions
;;

;; Initialize a user with starting reputation
(define-public (register-user)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? user-reputation caller)) err-already-exists)
        (map-set user-reputation caller u1)
        (ok true)
    )
)

;; Submit a portfolio piece
(define-public (submit-portfolio (title (string-ascii 50)) (description (string-utf8 500)) (ipfs-hash (string-ascii 64)))
    (let
        (
            (portfolio-id (+ (var-get portfolio-nonce) u1))
            (caller tx-sender)
        )
        (asserts! (> (len title) u0) err-invalid-input)
        (asserts! (> (len ipfs-hash) u0) err-invalid-input)

        ;; Create portfolio entry
        (map-set portfolios
            { portfolio-id: portfolio-id }
            {
                creator: caller,
                title: title,
                description: description,
                ipfs-hash: ipfs-hash,
                created-at: stacks-block-height,
                total-score: u0,
                vote-count: u0
            }
        )

        ;; Track creator ownership
        (map-set creator-portfolios
            { creator: caller, portfolio-id: portfolio-id }
            true
        )

        ;; Increment nonce
        (var-set portfolio-nonce portfolio-id)

        (ok portfolio-id)
    )
)

;; Rate a portfolio piece (1-10 scale)
(define-public (rate-portfolio (portfolio-id uint) (rating uint))
    (let
        (
            (caller tx-sender)
            (caller-reputation (default-to u0 (map-get? user-reputation caller)))
            (portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) err-not-found))
            (existing-rating (map-get? portfolio-ratings { portfolio-id: portfolio-id, rater: caller }))
        )
        ;; Validate inputs
        (asserts! (and (>= rating u1) (<= rating u10)) err-invalid-input)
        (asserts! (>= caller-reputation min-reputation-to-vote) err-insufficient-reputation)
        (asserts! (is-none existing-rating) err-already-voted)
        (asserts! (not (is-eq caller (get creator portfolio))) err-unauthorized)

        ;; Record rating
        (map-set portfolio-ratings
            { portfolio-id: portfolio-id, rater: caller }
            rating
        )

        ;; Update portfolio score
        (map-set portfolios
            { portfolio-id: portfolio-id }
            (merge portfolio {
                total-score: (+ (get total-score portfolio) rating),
                vote-count: (+ (get vote-count portfolio) u1)
            })
        )

        ;; Increase creator's reputation based on rating
        (if (>= rating u7)
            (increase-reputation (get creator portfolio) u1)
            (ok true)
        )
    )
)

;; Create a proposal for a creative initiative award
(define-public (create-proposal
    (title (string-ascii 50))
    (description (string-utf8 500))
    (portfolio-id uint)
    (award-amount uint))
    (let
        (
            (proposal-id (+ (var-get proposal-nonce) u1))
            (caller tx-sender)
            (caller-reputation (default-to u0 (map-get? user-reputation caller)))
            (portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) err-not-found))
        )
        ;; Validate proposer has sufficient reputation
        (asserts! (>= caller-reputation min-reputation-to-propose) err-insufficient-reputation)
        (asserts! (> (len title) u0) err-invalid-input)

        ;; Create proposal
        (map-set proposals
            { proposal-id: proposal-id }
            {
                proposer: caller,
                title: title,
                description: description,
                portfolio-id: portfolio-id,
                award-amount: award-amount,
                votes-for: u0,
                votes-against: u0,
                weighted-votes-for: u0,
                weighted-votes-against: u0,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height proposal-duration),
                executed: false,
                passed: false
            }
        )

        ;; Increment nonce
        (var-set proposal-nonce proposal-id)

        (ok proposal-id)
    )
)

;; Vote on a proposal with reputation-weighted voting
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (caller-reputation (default-to u0 (map-get? user-reputation caller)))
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (existing-vote (map-get? proposal-votes { proposal-id: proposal-id, voter: caller }))
        )
        ;; Validate voting conditions
        (asserts! (>= caller-reputation min-reputation-to-vote) err-insufficient-reputation)
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-closed)
        (asserts! (not (get executed proposal)) err-proposal-closed)

        ;; Record vote
        (map-set proposal-votes
            { proposal-id: proposal-id, voter: caller }
            { vote: vote-for, weight: caller-reputation }
        )

        ;; Update proposal vote counts
        (map-set proposals
            { proposal-id: proposal-id }
            (if vote-for
                (merge proposal {
                    votes-for: (+ (get votes-for proposal) u1),
                    weighted-votes-for: (+ (get weighted-votes-for proposal) caller-reputation)
                })
                (merge proposal {
                    votes-against: (+ (get votes-against proposal) u1),
                    weighted-votes-against: (+ (get weighted-votes-against proposal) caller-reputation)
                })
            )
        )

        (ok true)
    )
)

;; Execute a proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (portfolio (unwrap! (map-get? portfolios { portfolio-id: (get portfolio-id proposal) }) err-not-found))
        )
        ;; Validate execution conditions
        (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-closed)
        (asserts! (not (get executed proposal)) err-already-exists)

        ;; Determine if proposal passed (weighted votes)
        (let
            (
                (passed (> (get weighted-votes-for proposal) (get weighted-votes-against proposal)))
            )
            ;; Update proposal status
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal {
                    executed: true,
                    passed: passed
                })
            )

            ;; If passed, award reputation to creator
            (if passed
                (begin
                    (unwrap-panic (increase-reputation (get creator portfolio) (get award-amount proposal)))
                    (ok { executed: true, passed: true })
                )
                (ok { executed: true, passed: false })
            )
        )
    )
)

;; read only functions
;;

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
    (ok (default-to u0 (map-get? user-reputation user)))
)

;; Get portfolio details
(define-read-only (get-portfolio (portfolio-id uint))
    (ok (map-get? portfolios { portfolio-id: portfolio-id }))
)

;; Get portfolio average rating
(define-read-only (get-portfolio-average (portfolio-id uint))
    (match (map-get? portfolios { portfolio-id: portfolio-id })
        portfolio
            (if (> (get vote-count portfolio) u0)
                (ok (some (/ (get total-score portfolio) (get vote-count portfolio))))
                (ok none)
            )
        (ok none)
    )
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals { proposal-id: proposal-id }))
)

;; Get vote on proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
)

;; Get user's rating for a portfolio
(define-read-only (get-portfolio-rating (portfolio-id uint) (rater principal))
    (ok (map-get? portfolio-ratings { portfolio-id: portfolio-id, rater: rater }))
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal
            (ok (and
                (<= stacks-block-height (get end-block proposal))
                (not (get executed proposal))
            ))
        err-not-found
    )
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
    (ok (var-get proposal-nonce))
)

;; Get current portfolio nonce
(define-read-only (get-portfolio-nonce)
    (ok (var-get portfolio-nonce))
)

;; private functions
;;

;; Increase user reputation
(define-private (increase-reputation (user principal) (amount uint))
    (let
        (
            (current-rep (default-to u0 (map-get? user-reputation user)))
        )
        (map-set user-reputation user (+ current-rep amount))
        (ok true)
    )
)
