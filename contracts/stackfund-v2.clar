
;; Crowdfunding Contract v1.0
(define-constant ERR-NOT-FOUND (err u100))
(define-constant ERR-INVALID (err u101))
(define-constant ERR-NO-FUNDS (err u102))
(define-constant ERR-DEADLINE (err u103))
(define-constant ERR-TARGET (err u104))
(define-constant ERR-LOCKED (err u105))
(define-constant ERR-OVERFLOW (err u106))

;; Contract Data
(define-data-var next-id uint u1)

;; Principal Data Maps
(define-map campaigns 
  uint 
  {
    owner: principal,
    target: uint,
    deadline: uint,
    funded: uint,
    withdrawn: uint
  })

(define-map contributions 
  { campaign: uint, funder: principal } 
  { amount: uint })

;; Internal Functions
(define-private (validate-id (id uint))
  (is-some (get-campaign id)))

(define-private (check-owner (id uint))
  (let ((campaign-data (unwrap! (get-campaign id) ERR-NOT-FOUND)))
    (if (is-eq (get owner campaign-data) tx-sender)
        (ok true)
        ERR-INVALID)))

(define-private (get-campaign-data (id uint))
  (ok (unwrap! (get-campaign id) ERR-NOT-FOUND)))

(define-private (get-contribution-key (id uint))
  (if (validate-id id)
      (ok { campaign: id, funder: tx-sender })
      ERR-NOT-FOUND))

;; Read-Only Functions
(define-read-only (get-campaign (id uint))
  (map-get? campaigns id))

(define-read-only (get-balance (id uint) (who principal))
  (get amount
    (default-to { amount: u0 }
      (map-get? contributions { campaign: id, funder: who }))))

;; Public Functions
(define-public (create-campaign (target uint) (duration uint))
  (let ((id (var-get next-id)))
    (asserts! (> target u0) ERR-INVALID)
    (asserts! (> duration u0) ERR-INVALID)
    (asserts! (not (validate-id id)) ERR-LOCKED)
    (map-set campaigns id 
      { owner: tx-sender,
        target: target,
        deadline: duration,
        funded: u0,
        withdrawn: u0 })
    (var-set next-id (+ id u1))
    (ok id)))

(define-public (fund-campaign (id uint) (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID)
    (asserts! (validate-id id) ERR-NOT-FOUND)
    (let ((campaign (try! (get-campaign-data id)))
          (current-contribution (get-balance id tx-sender)))
      (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
      (let ((validated-id (unwrap! (ok id) ERR-NOT-FOUND)))
        (map-set contributions 
          { campaign: validated-id, funder: tx-sender }
          { amount: (+ current-contribution amount) })
        (ok (map-set campaigns validated-id 
              (merge campaign 
                { funded: (+ (get funded campaign) amount) })))))))

(define-public (withdraw-funds (id uint) (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID)
    (asserts! (validate-id id) ERR-NOT-FOUND)
    (try! (check-owner id))
    (let ((campaign (try! (get-campaign-data id)))
          (current-withdrawn (get withdrawn campaign))
          (total-funded (get funded campaign)))
      (asserts! (>= total-funded (get target campaign)) ERR-TARGET)
      (asserts! (<= (+ current-withdrawn amount) total-funded) ERR-NO-FUNDS)
      (try! (as-contract (stx-transfer? amount tx-sender (get owner campaign))))
      (ok (map-set campaigns id 
            (merge campaign 
              { withdrawn: (+ current-withdrawn amount) }))))))

(define-public (refund (id uint))
  (let ((campaign (try! (get-campaign-data id)))
        (contribution-key (try! (get-contribution-key id)))
        (refund-amount (get-balance id tx-sender)))
    (asserts! (validate-id id) ERR-NOT-FOUND)
    (asserts! (> refund-amount u0) ERR-NO-FUNDS)
    (asserts! (< (get funded campaign) (get target campaign)) ERR-TARGET)
    (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))
    (map-set contributions contribution-key { amount: u0 })
    (ok (map-set campaigns id
          (merge campaign 
            { funded: (- (get funded campaign) refund-amount) })))))
