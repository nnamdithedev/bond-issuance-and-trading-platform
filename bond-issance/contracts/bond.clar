;; BondForge Smart Contract
;; Theme: Decentralized bond issuance and trading platform
;; Where Trust Bonds with Capital

;; Define constants
(define-constant ERR-NOT-BOND-ISSUER (err u100))
(define-constant ERR-BOND-SUBSCRIBED (err u101))
(define-constant ERR-INSUFFICIENT-FUNDS (err u102))
(define-constant ERR-BOND-INACTIVE (err u103))
(define-constant ERR-BOND-NOT-MATURED (err u104))
(define-constant ERR-UNAUTHORIZED (err u105))
(define-constant ERR-INVALID-INSTRUMENT (err u106))
(define-constant ERR-BOND-ALREADY-CANCELLED (err u107))

;; Initialize BondForge instrument counter
(define-data-var bondforge-instrument-counter uint u0)

;; Define data maps
(define-map bondforge-instruments 
  { instrument-id: uint }
  {
    bond-issuer: principal,
    yield-investor: (optional principal),
    principal-amount: uint,
    coupon-rate: uint,
    maturity-period: uint,
    issue-block: (optional uint),
    bond-status: (string-ascii 25)
  }
)

(define-map bondforge-treasury principal uint)

;; Define functions
(define-public (issue-bond-offering (principal-amount uint) (coupon-rate uint) (maturity-period uint))
  (let ((instrument-id (+ (var-get bondforge-instrument-counter) u1)))
    (map-set bondforge-instruments 
      { instrument-id: instrument-id }
      {
        bond-issuer: tx-sender,
        yield-investor: none,
        principal-amount: principal-amount,
        coupon-rate: coupon-rate,
        maturity-period: maturity-period,
        issue-block: none,
        bond-status: "OPEN_FOR_SUBSCRIPTION"
      }
    )
    (var-set bondforge-instrument-counter instrument-id)
    (ok instrument-id)
  )
)

(define-public (subscribe-to-bond (instrument-id uint))
  (let (
    (instrument (unwrap! (map-get? bondforge-instruments { instrument-id: instrument-id }) ERR-BOND-INACTIVE))
    (subscriber-funds (default-to u0 (map-get? bondforge-treasury tx-sender)))
  )
    (asserts! (is-none (get yield-investor instrument)) ERR-BOND-SUBSCRIBED)
    (asserts! (>= subscriber-funds (get principal-amount instrument)) ERR-INSUFFICIENT-FUNDS)
    (asserts! (is-eq (get bond-status instrument) "OPEN_FOR_SUBSCRIPTION") ERR-BOND-INACTIVE)
    
    (map-set bondforge-instruments { instrument-id: instrument-id }
      (merge instrument { 
        yield-investor: (some tx-sender),
        issue-block: (some block-height),
        bond-status: "ACTIVE"
      })
    )
    (map-set bondforge-treasury tx-sender (- subscriber-funds (get principal-amount instrument)))
    (map-set bondforge-treasury (get bond-issuer instrument) 
      (+ (default-to u0 (map-get? bondforge-treasury (get bond-issuer instrument))) (get principal-amount instrument)))
    (ok true)
  )
)

(define-public (redeem-at-maturity (instrument-id uint))
  (let (
    (instrument (unwrap! (map-get? bondforge-instruments { instrument-id: instrument-id }) ERR-BOND-INACTIVE))
    (issuer-funds (default-to u0 (map-get? bondforge-treasury tx-sender)))
    (maturity-value (+ (get principal-amount instrument) (/ (* (get principal-amount instrument) (get coupon-rate instrument)) u100)))
  )
    (asserts! (is-eq (get bond-issuer instrument) tx-sender) ERR-NOT-BOND-ISSUER)
    (asserts! (is-eq (get bond-status instrument) "ACTIVE") ERR-BOND-INACTIVE)
    (asserts! (>= (- block-height (unwrap! (get issue-block instrument) ERR-BOND-INACTIVE)) (get maturity-period instrument)) ERR-BOND-NOT-MATURED)
    (asserts! (>= issuer-funds maturity-value) ERR-INSUFFICIENT-FUNDS)
    
    (map-set bondforge-treasury tx-sender (- issuer-funds maturity-value))
    (map-set bondforge-treasury (unwrap! (get yield-investor instrument) ERR-BOND-INACTIVE) 
      (+ (default-to u0 (map-get? bondforge-treasury (unwrap! (get yield-investor instrument) ERR-BOND-INACTIVE))) maturity-value))
    (map-set bondforge-instruments { instrument-id: instrument-id } (merge instrument { bond-status: "MATURED" }))
    (ok true)
  )
)

;; NEW FUNCTION 1: Cancel bond offering (only issuer can cancel before subscription)
(define-public (cancel-bond-offering (instrument-id uint))
  (let (
    (instrument (unwrap! (map-get? bondforge-instruments { instrument-id: instrument-id }) ERR-INVALID-INSTRUMENT))
  )
    (asserts! (is-eq (get bond-issuer instrument) tx-sender) ERR-NOT-BOND-ISSUER)
    (asserts! (is-eq (get bond-status instrument) "OPEN_FOR_SUBSCRIPTION") ERR-BOND-ALREADY-CANCELLED)
    (asserts! (is-none (get yield-investor instrument)) ERR-BOND-SUBSCRIBED)
    
    (map-set bondforge-instruments { instrument-id: instrument-id } 
      (merge instrument { bond-status: "CANCELLED" }))
    (ok true)
  )
)

;; NEW FUNCTION 2: Deposit funds to treasury
(define-public (deposit-to-treasury (amount uint))
  (let (
    (current-balance (default-to u0 (map-get? bondforge-treasury tx-sender)))
  )
    (asserts! (> amount u0) ERR-INSUFFICIENT-FUNDS)
    (map-set bondforge-treasury tx-sender (+ current-balance amount))
    (ok true)
  )
)

;; NEW FUNCTION 3: Early redemption with penalty (investor can redeem early with reduced yield)
(define-public (early-redemption (instrument-id uint))
  (let (
    (instrument (unwrap! (map-get? bondforge-instruments { instrument-id: instrument-id }) ERR-BOND-INACTIVE))
    (investor (unwrap! (get yield-investor instrument) ERR-UNAUTHORIZED))
    (blocks-passed (- block-height (unwrap! (get issue-block instrument) ERR-BOND-INACTIVE)))
    (maturity-blocks (get maturity-period instrument))
    (principal-amt (get principal-amount instrument))
    ;; Calculate partial yield based on time passed (50% penalty for early redemption)
    (partial-yield (/ (* (/ (* principal-amt (get coupon-rate instrument)) u100) blocks-passed) (* maturity-blocks u2)))
    (redemption-value (+ principal-amt partial-yield))
    (issuer-funds (default-to u0 (map-get? bondforge-treasury (get bond-issuer instrument))))
  )
    (asserts! (is-eq investor tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get bond-status instrument) "ACTIVE") ERR-BOND-INACTIVE)
    (asserts! (< blocks-passed maturity-blocks) ERR-BOND-NOT-MATURED)
    (asserts! (>= issuer-funds redemption-value) ERR-INSUFFICIENT-FUNDS)
    
    (map-set bondforge-treasury (get bond-issuer instrument) (- issuer-funds redemption-value))
    (map-set bondforge-treasury tx-sender 
      (+ (default-to u0 (map-get? bondforge-treasury tx-sender)) redemption-value))
    (map-set bondforge-instruments { instrument-id: instrument-id } 
      (merge instrument { bond-status: "EARLY_REDEEMED" }))
    (ok redemption-value)
  )
)

;; Read-only functions
(define-read-only (get-bond-details (instrument-id uint))
  (map-get? bondforge-instruments { instrument-id: instrument-id })
)

(define-read-only (get-treasury-balance (participant principal))
  (default-to u0 (map-get? bondforge-treasury participant))
)

(define-read-only (get-bondforge-overview)
  {
    total-instruments: (var-get bondforge-instrument-counter),
    contract-name: "BondForge - Where Trust Bonds with Capital"
  }
)

;; NEW READ-ONLY FUNCTION: Calculate current yield for active bonds
(define-read-only (calculate-current-yield (instrument-id uint))
  (match (map-get? bondforge-instruments { instrument-id: instrument-id })
    instrument 
      (if (and (is-eq (get bond-status instrument) "ACTIVE") (is-some (get issue-block instrument)))
        (let (
          (blocks-passed (- block-height (unwrap-panic (get issue-block instrument))))
          (maturity-blocks (get maturity-period instrument))
          (principal-amt (get principal-amount instrument))
          (total-yield (/ (* principal-amt (get coupon-rate instrument)) u100))
        )
          (if (>= blocks-passed maturity-blocks)
            (some total-yield)
            (some (/ (* total-yield blocks-passed) maturity-blocks))
          )
        )
        none
      )
    none
  )
)

;; NEW READ-ONLY FUNCTION: Get all bonds for a specific participant
(define-read-only (get-participant-bonds (participant principal))
  (let (
    (counter (var-get bondforge-instrument-counter))
  )
    ;; Note: In a full implementation, you'd want to maintain separate maps
    ;; for efficient querying. This is a simplified version.
    {
      message: "Use instrument IDs 1 through total-instruments to query individual bonds",
      total-instruments: counter,
      participant: participant
    }
  )
)