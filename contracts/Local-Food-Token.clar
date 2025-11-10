(define-fungible-token local-food-token)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-not-farmer (err u103))
(define-constant err-product-not-found (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-already-registered (err u106))
(define-constant err-not-enough-tokens (err u107))
(define-constant err-purchase-failed (err u108))
(define-constant err-reward-failed (err u109))
(define-constant err-already-reserved (err u110))
(define-constant err-reservation-not-found (err u111))
(define-constant err-reservation-expired (err u112))
(define-constant err-not-reservation-owner (err u113))

(define-data-var token-name (string-ascii 32) "Local Food Token")
(define-data-var token-symbol (string-ascii 10) "LFT")
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var total-supply uint u0)

(define-map farmers
    principal
    {
        name: (string-ascii 64),
        location: (string-ascii 128),
        verified: bool,
        products-count: uint,
        total-sales: uint,
        registration-block: uint,
    }
)

(define-map products
    uint
    {
        farmer: principal,
        name: (string-ascii 64),
        description: (string-ascii 256),
        price-per-unit: uint,
        available-quantity: uint,
        category: (string-ascii 32),
        organic: bool,
        harvest-date: uint,
        active: bool,
    }
)

(define-map purchases
    uint
    {
        buyer: principal,
        product-id: uint,
        quantity: uint,
        total-cost: uint,
        purchase-block: uint,
        farmer: principal,
    }
)

(define-map user-stats
    principal
    {
        total-purchases: uint,
        total-spent: uint,
        loyalty-points: uint,
        last-purchase-block: uint,
    }
)

(define-map reservations
    {
        product-id: uint,
        buyer: principal,
    }
    {
        quantity: uint,
        expires-at: uint,
    }
)

(define-map product-reserved-quantity
    uint
    uint
)

(define-data-var next-product-id uint u1)
(define-data-var next-purchase-id uint u1)
(define-data-var loyalty-rate uint u10)
(define-data-var farmer-reward-rate uint u5)
(define-data-var reservation-timeout uint u144)

(define-public (set-token-uri (new-uri (optional (string-utf8 256))))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set token-uri new-uri)
        (ok true)
    )
)

(define-read-only (get-name)
    (ok (var-get token-name))
)

(define-read-only (get-symbol)
    (ok (var-get token-symbol))
)

(define-read-only (get-decimals)
    (ok u6)
)

(define-read-only (get-balance (who principal))
    (ok (ft-get-balance local-food-token who))
)

(define-read-only (get-total-supply)
    (ok (ft-get-supply local-food-token))
)

(define-read-only (get-token-uri)
    (ok (var-get token-uri))
)

(define-public (transfer
        (amount uint)
        (from principal)
        (to principal)
        (memo (optional (buff 34)))
    )
    (begin
        (asserts! (or (is-eq from tx-sender) (is-eq from contract-owner))
            err-not-token-owner
        )
        (ft-transfer? local-food-token amount from to)
    )
)

(define-public (mint
        (recipient principal)
        (amount uint)
    )
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (ft-mint? local-food-token amount recipient)
    )
)

(define-public (burn (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (ft-burn? local-food-token amount tx-sender)
    )
)

(define-public (register-farmer
        (name (string-ascii 64))
        (location (string-ascii 128))
    )
    (let ((farmer-data (map-get? farmers tx-sender)))
        (asserts! (is-none farmer-data) err-already-registered)
        (map-set farmers tx-sender {
            name: name,
            location: location,
            verified: false,
            products-count: u0,
            total-sales: u0,
            registration-block: stacks-block-height,
        })
        (try! (ft-mint? local-food-token u1000000 tx-sender))
        (ok true)
    )
)

(define-public (verify-farmer (farmer principal))
    (let ((farmer-data (unwrap! (map-get? farmers farmer) err-not-farmer)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set farmers farmer (merge farmer-data { verified: true }))
        (try! (ft-mint? local-food-token u2000000 farmer))
        (ok true)
    )
)

(define-public (add-product
        (name (string-ascii 64))
        (description (string-ascii 256))
        (price-per-unit uint)
        (quantity uint)
        (category (string-ascii 32))
        (organic bool)
        (harvest-date uint)
    )
    (let (
            (product-id (var-get next-product-id))
            (farmer-data (unwrap! (map-get? farmers tx-sender) err-not-farmer))
        )
        (asserts! (> price-per-unit u0) err-invalid-amount)
        (asserts! (> quantity u0) err-invalid-amount)
        (map-set products product-id {
            farmer: tx-sender,
            name: name,
            description: description,
            price-per-unit: price-per-unit,
            available-quantity: quantity,
            category: category,
            organic: organic,
            harvest-date: harvest-date,
            active: true,
        })
        (map-set farmers tx-sender
            (merge farmer-data { products-count: (+ (get products-count farmer-data) u1) })
        )
        (var-set next-product-id (+ product-id u1))
        (ok product-id)
    )
)

(define-public (update-product-quantity
        (product-id uint)
        (new-quantity uint)
    )
    (let ((product-data (unwrap! (map-get? products product-id) err-product-not-found)))
        (asserts! (is-eq (get farmer product-data) tx-sender) err-not-farmer)
        (map-set products product-id
            (merge product-data { available-quantity: new-quantity })
        )
        (ok true)
    )
)

(define-public (deactivate-product (product-id uint))
    (let ((product-data (unwrap! (map-get? products product-id) err-product-not-found)))
        (asserts! (is-eq (get farmer product-data) tx-sender) err-not-farmer)
        (map-set products product-id (merge product-data { active: false }))
        (ok true)
    )
)

(define-public (purchase-product
        (product-id uint)
        (quantity uint)
    )
    (let (
            (product-data (unwrap! (map-get? products product-id) err-product-not-found))
            (total-cost (* (get price-per-unit product-data) quantity))
            (farmer (get farmer product-data))
            (purchase-id (var-get next-purchase-id))
            (current-user-stats (default-to {
                total-purchases: u0,
                total-spent: u0,
                loyalty-points: u0,
                last-purchase-block: u0,
            }
                (map-get? user-stats tx-sender)
            ))
            (current-farmer-stats (unwrap! (map-get? farmers farmer) err-not-farmer))
        )
        (asserts! (get active product-data) err-product-not-found)
        (asserts! (>= (get available-quantity product-data) quantity)
            err-invalid-amount
        )
        (asserts! (>= (ft-get-balance local-food-token tx-sender) total-cost)
            err-insufficient-balance
        )

        (try! (ft-transfer? local-food-token total-cost tx-sender farmer))

        (map-set products product-id
            (merge product-data { available-quantity: (- (get available-quantity product-data) quantity) })
        )

        (map-set purchases purchase-id {
            buyer: tx-sender,
            product-id: product-id,
            quantity: quantity,
            total-cost: total-cost,
            purchase-block: stacks-block-height,
            farmer: farmer,
        })

        (map-set user-stats tx-sender {
            total-purchases: (+ (get total-purchases current-user-stats) u1),
            total-spent: (+ (get total-spent current-user-stats) total-cost),
            loyalty-points: (+ (get loyalty-points current-user-stats)
                (/ total-cost (var-get loyalty-rate))
            ),
            last-purchase-block: stacks-block-height,
        })

        (map-set farmers farmer
            (merge current-farmer-stats { total-sales: (+ (get total-sales current-farmer-stats) total-cost) })
        )

        (var-set next-purchase-id (+ purchase-id u1))
        (try! (ft-mint? local-food-token (/ total-cost (var-get farmer-reward-rate))
            farmer
        ))
        (ok purchase-id)
    )
)

(define-public (redeem-loyalty-points (points uint))
    (let ((user-data (unwrap! (map-get? user-stats tx-sender) err-not-token-owner)))
        (asserts! (>= (get loyalty-points user-data) points)
            err-not-enough-tokens
        )
        (asserts! (> points u0) err-invalid-amount)
        (map-set user-stats tx-sender
            (merge user-data { loyalty-points: (- (get loyalty-points user-data) points) })
        )
        (try! (ft-mint? local-food-token points tx-sender))
        (ok true)
    )
)

(define-public (set-loyalty-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-rate u0) err-invalid-amount)
        (var-set loyalty-rate new-rate)
        (ok true)
    )
)

(define-public (set-farmer-reward-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-rate u0) err-invalid-amount)
        (var-set farmer-reward-rate new-rate)
        (ok true)
    )
)

(define-read-only (get-farmer (farmer principal))
    (map-get? farmers farmer)
)

(define-read-only (get-product (product-id uint))
    (map-get? products product-id)
)

(define-read-only (get-purchase (purchase-id uint))
    (map-get? purchases purchase-id)
)

(define-read-only (get-user-stats (user principal))
    (map-get? user-stats user)
)

(define-read-only (get-contract-info)
    {
        total-supply: (ft-get-supply local-food-token),
        next-product-id: (var-get next-product-id),
        next-purchase-id: (var-get next-purchase-id),
        loyalty-rate: (var-get loyalty-rate),
        farmer-reward-rate: (var-get farmer-reward-rate),
    }
)

(define-public (reserve-product
        (product-id uint)
        (quantity uint)
    )
    (let (
            (product-data (unwrap! (map-get? products product-id) err-product-not-found))
            (reservation-key {
                product-id: product-id,
                buyer: tx-sender,
            })
            (existing-reservation (map-get? reservations reservation-key))
            (current-reserved (default-to u0 (map-get? product-reserved-quantity product-id)))
            (available (- (get available-quantity product-data) current-reserved))
            (expiry (+ stacks-block-height (var-get reservation-timeout)))
        )
        (asserts! (get active product-data) err-product-not-found)
        (asserts! (> quantity u0) err-invalid-amount)
        (asserts! (is-none existing-reservation) err-already-reserved)
        (asserts! (>= available quantity) err-invalid-amount)

        (map-set reservations reservation-key {
            quantity: quantity,
            expires-at: expiry,
        })
        (map-set product-reserved-quantity product-id
            (+ current-reserved quantity)
        )
        (ok expiry)
    )
)

(define-public (cancel-reservation (product-id uint))
    (let (
            (reservation-key {
                product-id: product-id,
                buyer: tx-sender,
            })
            (reservation (unwrap! (map-get? reservations reservation-key)
                err-reservation-not-found
            ))
            (current-reserved (unwrap! (map-get? product-reserved-quantity product-id)
                err-product-not-found
            ))
        )
        (map-delete reservations reservation-key)
        (map-set product-reserved-quantity product-id
            (- current-reserved (get quantity reservation))
        )
        (ok true)
    )
)

(define-public (purchase-reserved-product (product-id uint))
    (let (
            (reservation-key {
                product-id: product-id,
                buyer: tx-sender,
            })
            (reservation (unwrap! (map-get? reservations reservation-key)
                err-reservation-not-found
            ))
            (quantity (get quantity reservation))
            (expires-at (get expires-at reservation))
            (product-data (unwrap! (map-get? products product-id) err-product-not-found))
            (total-cost (* (get price-per-unit product-data) quantity))
            (farmer (get farmer product-data))
            (purchase-id (var-get next-purchase-id))
            (current-user-stats (default-to {
                total-purchases: u0,
                total-spent: u0,
                loyalty-points: u0,
                last-purchase-block: u0,
            }
                (map-get? user-stats tx-sender)
            ))
            (current-farmer-stats (unwrap! (map-get? farmers farmer) err-not-farmer))
            (current-reserved (unwrap! (map-get? product-reserved-quantity product-id)
                err-product-not-found
            ))
        )
        (asserts! (get active product-data) err-product-not-found)
        (asserts! (<= stacks-block-height expires-at) err-reservation-expired)
        (asserts! (>= (ft-get-balance local-food-token tx-sender) total-cost)
            err-insufficient-balance
        )

        (try! (ft-transfer? local-food-token total-cost tx-sender farmer))

        (map-set products product-id
            (merge product-data { available-quantity: (- (get available-quantity product-data) quantity) })
        )

        (map-set purchases purchase-id {
            buyer: tx-sender,
            product-id: product-id,
            quantity: quantity,
            total-cost: total-cost,
            purchase-block: stacks-block-height,
            farmer: farmer,
        })

        (map-set user-stats tx-sender {
            total-purchases: (+ (get total-purchases current-user-stats) u1),
            total-spent: (+ (get total-spent current-user-stats) total-cost),
            loyalty-points: (+ (get loyalty-points current-user-stats)
                (/ total-cost (var-get loyalty-rate))
            ),
            last-purchase-block: stacks-block-height,
        })

        (map-set farmers farmer
            (merge current-farmer-stats { total-sales: (+ (get total-sales current-farmer-stats) total-cost) })
        )

        (var-set next-purchase-id (+ purchase-id u1))
        (try! (ft-mint? local-food-token (/ total-cost (var-get farmer-reward-rate))
            farmer
        ))

        (map-delete reservations reservation-key)
        (map-set product-reserved-quantity product-id
            (- current-reserved quantity)
        )
        (ok purchase-id)
    )
)

(define-public (clear-expired-reservation
        (product-id uint)
        (buyer principal)
    )
    (let (
            (reservation-key {
                product-id: product-id,
                buyer: buyer,
            })
            (reservation (unwrap! (map-get? reservations reservation-key)
                err-reservation-not-found
            ))
            (current-reserved (unwrap! (map-get? product-reserved-quantity product-id)
                err-product-not-found
            ))
        )
        (asserts! (> stacks-block-height (get expires-at reservation))
            err-reservation-not-found
        )
        (map-delete reservations reservation-key)
        (map-set product-reserved-quantity product-id
            (- current-reserved (get quantity reservation))
        )
        (ok true)
    )
)

(define-public (set-reservation-timeout (new-timeout uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-timeout u0) err-invalid-amount)
        (var-set reservation-timeout new-timeout)
        (ok true)
    )
)

(define-read-only (get-reservation
        (product-id uint)
        (buyer principal)
    )
    (map-get? reservations {
        product-id: product-id,
        buyer: buyer,
    })
)

(define-read-only (get-product-reserved-quantity (product-id uint))
    (default-to u0 (map-get? product-reserved-quantity product-id))
)

(define-read-only (get-product-available-unreserved (product-id uint))
    (match (map-get? products product-id)
        product-data (let ((reserved (default-to u0 (map-get? product-reserved-quantity product-id))))
            (some (- (get available-quantity product-data) reserved))
        )
        none
    )
)

(begin
    (try! (ft-mint? local-food-token u10000000 contract-owner))
    (var-set total-supply u10000000)
)
(define-constant prr-rating-min u1)
(define-constant prr-rating-max u5)
(define-constant prr-err-bounds u400)
(define-constant prr-err-exists u409)
(define-constant prr-err-not-found u404)

(define-map prr-reviews
    {
        pid: uint,
        rev: principal,
    }
    {
        rating: uint,
        text: (buff 280),
    }
)

(define-map prr-stats
    { pid: uint }
    {
        count: uint,
        sum: uint,
    }
)

(define-public (prr-create
        (product-id uint)
        (rating uint)
        (text (buff 280))
    )
    (if (or (< rating prr-rating-min) (> rating prr-rating-max))
        (err prr-err-bounds)
        (let (
                (key {
                    pid: product-id,
                    rev: tx-sender,
                })
                (existing (map-get? prr-reviews key))
            )
            (if (is-some existing)
                (err prr-err-exists)
                (let (
                        (stats-key { pid: product-id })
                        (stats (default-to {
                            count: u0,
                            sum: u0,
                        }
                            (map-get? prr-stats stats-key)
                        ))
                        (new-count (+ (get count stats) u1))
                        (new-sum (+ (get sum stats) rating))
                    )
                    (begin
                        (map-set prr-reviews key {
                            rating: rating,
                            text: text,
                        })
                        (map-set prr-stats stats-key {
                            count: new-count,
                            sum: new-sum,
                        })
                        (ok true)
                    )
                )
            )
        )
    )
)

(define-public (prr-update
        (product-id uint)
        (rating uint)
        (text (buff 280))
    )
    (begin
        (asserts! (>= rating prr-rating-min) (err prr-err-bounds))
        (asserts! (<= rating prr-rating-max) (err prr-err-bounds))
        (let (
                (key {
                    pid: product-id,
                    rev: tx-sender,
                })
                (existing (map-get? prr-reviews key))
            )
            (asserts! (is-some existing) (err prr-err-not-found))
            (let (
                    (old (unwrap! (map-get? prr-reviews key) (err prr-err-not-found)))
                    (stats-key { pid: product-id })
                    (stats (unwrap! (map-get? prr-stats stats-key)
                        (err prr-err-not-found)
                    ))
                    (new-sum (+ (- (get sum stats) (get rating old)) rating))
                    (new-count (get count stats))
                )
                (begin
                    (map-set prr-reviews key {
                        rating: rating,
                        text: text,
                    })
                    (map-set prr-stats stats-key {
                        count: new-count,
                        sum: new-sum,
                    })
                    (ok true)
                )
            )
        )
    )
)

(define-public (prr-remove (product-id uint))
    (begin
        (let (
                (key {
                    pid: product-id,
                    rev: tx-sender,
                })
                (maybe (map-get? prr-reviews key))
            )
            (asserts! (is-some maybe) (err prr-err-not-found))
            (let (
                    (old (unwrap! (map-get? prr-reviews key) (err prr-err-not-found)))
                    (stats-key { pid: product-id })
                    (stats (unwrap! (map-get? prr-stats stats-key)
                        (err prr-err-not-found)
                    ))
                    (current-count (get count stats))
                    (current-sum (get sum stats))
                    (new-count (- current-count u1))
                    (new-sum (- current-sum (get rating old)))
                )
                (begin
                    (map-delete prr-reviews key)
                    (if (is-eq new-count u0)
                        (map-delete prr-stats stats-key)
                        (map-set prr-stats stats-key {
                            count: new-count,
                            sum: new-sum,
                        })
                    )
                    (ok true)
                )
            )
        )
    )
)

(define-read-only (prr-get-review
        (product-id uint)
        (reviewer principal)
    )
    (map-get? prr-reviews {
        pid: product-id,
        rev: reviewer,
    })
)

(define-read-only (prr-has-review
        (product-id uint)
        (reviewer principal)
    )
    (is-some (map-get? prr-reviews {
        pid: product-id,
        rev: reviewer,
    }))
)

(define-read-only (prr-get-stats (product-id uint))
    (map-get? prr-stats { pid: product-id })
)

(define-read-only (prr-get-avg (product-id uint))
    (let ((s (map-get? prr-stats { pid: product-id })))
        (match s
            stats (some (/ (get sum stats) (get count stats)))
            none
        )
    )
)
