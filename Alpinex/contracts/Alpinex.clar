;; Alpinex - Decentralized Alpine Expedition Management Protocol
;; A sophisticated smart contract system for managing succession protocols 
;; and resource allocation in mountain climbing expeditions on the Stacks blockchain

;; Error codes
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-EXPEDITION-ALREADY-LAUNCHED (err u101))
(define-constant ERR-EXPEDITION-NOT-FOUND (err u102))
(define-constant ERR-INVALID-CLIMBER (err u103))
(define-constant ERR-PROTOCOL-INITIATED (err u104))
(define-constant ERR-INSUFFICIENT-SUPPLIES (err u105))
(define-constant ERR-INVALID-CLIMB-DURATION (err u106))
(define-constant ERR-ZERO-RATION (err u107))
(define-constant ERR-INVALID-GUIDE (err u108))
(define-constant ERR-INVALID-SUPPLY-TYPE (err u109))
(define-constant ERR-INVALID-CLIMB-LOG (err u110))
(define-constant ERR-INVALID-RATION-RATIO (err u111))

;; Constants for validation
(define-constant VALID-SUPPLY-TYPES (list 
    "OXYGEN-TANKS"
    "CLIMBING-GEAR"
    "SURVIVAL-KITS"
    "MAPPING-TOOLS"
    "SHELTER-PODS"
    "WEATHER-DATA"
))

(define-constant MAX-RATION-RATIO u100)
(define-constant MIN-RATION-RATIO u1)
(define-constant MAX-CLIMB-DURATION u31536000) ;; 365 days in seconds
(define-constant MIN-CLIMB-DURATION u2592000) ;; 30 days in seconds

;; Data Maps - Core storage structures for Alpinex operations
(define-map alpinex-expeditions
    principal
    {
        climbing: bool,
        mountain-guide: principal,
        last-protocol-check: uint,
        protocol-initiated: bool,
        total-rations: uint
    }
)

(define-map alpinex-climbers
    { expedition-leader: principal, climber: principal }
    {
        supply-ration: uint,
        supply-type: (string-ascii 13),
        climb-log: (optional (string-utf8 256))
    }
)

(define-map alpinex-leader-metrics
    principal
    {
        last-basecamp-contact: uint,
        climb-rotation: uint
    }
)

;; Define data variables
(define-data-var mountain-rescue principal tx-sender)
(define-data-var minimum-climb-rotation uint MIN-CLIMB-DURATION)
(define-data-var maximum-climb-rotation uint MAX-CLIMB-DURATION)

;; Private validation functions
(define-private (validate-climb-log (log (optional (string-utf8 256))))
    (match log
        climb-entry (and 
            (is-some log)
            (< (len climb-entry) u256)
            (> (len climb-entry) u0)
            (not (is-eq climb-entry u""))
        )
        true
    )
)

(define-private (validate-supply-type (supply (string-ascii 13)))
    (and
        (not (is-eq supply ""))
        (is-some (index-of VALID-SUPPLY-TYPES supply))
    )
)

(define-private (validate-ration-ratio (ration uint))
    (and 
        (>= ration MIN-RATION-RATIO)
        (<= ration MAX-RATION-RATIO)
    )
)

(define-private (validate-climb-duration (climb uint))
    (and 
        (>= climb MIN-CLIMB-DURATION)
        (<= climb MAX-CLIMB-DURATION)
        (> climb u0)
    )
)

(define-private (sanitize-log (input (string-utf8 256)))
    (let 
        (
            (default-log u"INVALID")
        )
        (if (> (len input) u0)
            input
            default-log
        )
    )
)

(define-private (sanitize-climb (climb uint))
    (if (and (>= climb MIN-CLIMB-DURATION) (<= climb MAX-CLIMB-DURATION))
        climb
        MIN-CLIMB-DURATION
    )
)

(define-private (sanitize-ration (ration uint))
    (if (and (>= ration MIN-RATION-RATIO) (<= ration MAX-RATION-RATIO))
        ration
        MIN-RATION-RATIO
    )
)

;; Public functions - Core Alpinex functionality

;; Launch new alpine expedition with Alpinex protocol
(define-public (launch-expedition (mountain-guide principal))
    (let
        (
            (leader tx-sender)
        )
        (asserts! (not (is-eq mountain-guide leader)) ERR-INVALID-GUIDE)
        (asserts! (is-none (map-get? alpinex-expeditions leader)) ERR-EXPEDITION-ALREADY-LAUNCHED)
        (ok (map-set alpinex-expeditions
            leader
            {
                climbing: true,
                mountain-guide: mountain-guide,
                last-protocol-check: block-height,
                protocol-initiated: false,
                total-rations: u0
            }
        ))
    )
)

;; Assign expedition climber with comprehensive input validation
(define-public (assign-climber (climber principal) (ration uint) (supply (string-ascii 13)) (log (optional (string-utf8 256))))
    (let
        (
            (leader tx-sender)
            (expedition-data (unwrap! (map-get? alpinex-expeditions leader) ERR-EXPEDITION-NOT-FOUND))
            (current-climber-data (map-get? alpinex-climbers { expedition-leader: leader, climber: climber }))
            (current-ration (default-to u0 (get supply-ration current-climber-data)))
            (sanitized-ration (sanitize-ration ration))
            (is-valid-ration (validate-ration-ratio sanitized-ration))
        )
        (asserts! (not (is-eq climber leader)) ERR-INVALID-CLIMBER)
        (asserts! (not (get protocol-initiated expedition-data)) ERR-PROTOCOL-INITIATED)
        (asserts! is-valid-ration ERR-ZERO-RATION)
        (asserts! (validate-supply-type supply) ERR-INVALID-SUPPLY-TYPE)
        (asserts! (validate-climb-log log) ERR-INVALID-CLIMB-LOG)
        (asserts! (<= (- (+ (get total-rations expedition-data) sanitized-ration) current-ration) MAX-RATION-RATIO) ERR-INVALID-RATION-RATIO)
        
        ;; Update total rations in expedition
        (map-set alpinex-expeditions
            leader
            (merge expedition-data { 
                total-rations: (- (+ (get total-rations expedition-data) sanitized-ration) current-ration), 
                last-protocol-check: block-height
            })
        )
        
        ;; Set climber data
        (ok (map-set alpinex-climbers
            { expedition-leader: leader, climber: climber }
            {
                supply-ration: sanitized-ration,
                supply-type: supply,
                climb-log: log
            }
        ))
    )
)

;; Submit basecamp contact report with enhanced rotation validation
(define-public (submit-basecamp-report (optional-rotation (optional uint)))
    (let
        (
            (leader tx-sender)
            (current-time block-height)
            (raw-rotation (match optional-rotation
                rotation rotation
                (var-get minimum-climb-rotation)
            ))
            (sanitized-rotation (sanitize-climb raw-rotation))
        )
        (asserts! (validate-climb-duration sanitized-rotation) ERR-INVALID-CLIMB-DURATION)
        
        (ok (map-set alpinex-leader-metrics
            leader
            {
                last-basecamp-contact: current-time,
                climb-rotation: sanitized-rotation
            }
        ))
    )
)

;; Execute Alpinex succession protocol
(define-public (execute-succession-protocol (expedition-leader principal))
    (let
        (
            (guide tx-sender)
            (expedition-data (unwrap! (map-get? alpinex-expeditions expedition-leader) ERR-EXPEDITION-NOT-FOUND))
            (metrics-data (unwrap! (map-get? alpinex-leader-metrics expedition-leader) ERR-EXPEDITION-NOT-FOUND))
        )
        (asserts! (is-eq guide (get mountain-guide expedition-data)) ERR-ACCESS-DENIED)
        (asserts! (get climbing expedition-data) ERR-ACCESS-DENIED)
        (asserts! (not (get protocol-initiated expedition-data)) ERR-PROTOCOL-INITIATED)
        (asserts! (> block-height (+ (get last-basecamp-contact metrics-data) (get climb-rotation metrics-data))) ERR-ACCESS-DENIED)
        (asserts! (> (get total-rations expedition-data) u0) ERR-INVALID-CLIMBER)
        
        (ok (map-set alpinex-expeditions
            expedition-leader
            (merge expedition-data { 
                protocol-initiated: true,
                climbing: false,
                last-protocol-check: block-height
            })
        ))
    )
)

;; Descend expedition from Alpinex network
(define-public (descend-expedition)
    (let
        (
            (leader tx-sender)
            (expedition-data (unwrap! (map-get? alpinex-expeditions leader) ERR-EXPEDITION-NOT-FOUND))
        )
        (asserts! (not (get protocol-initiated expedition-data)) ERR-PROTOCOL-INITIATED)
        (ok (map-set alpinex-expeditions
            leader
            (merge expedition-data { 
                climbing: false,
                last-protocol-check: block-height
            })
        ))
    )
)

;; Update mountain guide in Alpinex system
(define-public (update-mountain-guide (new-guide principal))
    (let
        (
            (leader tx-sender)
            (expedition-data (unwrap! (map-get? alpinex-expeditions leader) ERR-EXPEDITION-NOT-FOUND))
        )
        (asserts! (not (is-eq new-guide leader)) ERR-INVALID-GUIDE)
        (asserts! (not (get protocol-initiated expedition-data)) ERR-PROTOCOL-INITIATED)
        (ok (map-set alpinex-expeditions
            leader
            (merge expedition-data { 
                mountain-guide: new-guide,
                last-protocol-check: block-height
            })
        ))
    )
)

;; Read-only functions - Alpinex data access

;; Get expedition details from Alpinex registry
(define-read-only (get-expedition (leader principal))
    (map-get? alpinex-expeditions leader)
)

;; Get climber details from Alpinex system
(define-read-only (get-climber (expedition-leader principal) (climber principal))
    (map-get? alpinex-climbers { expedition-leader: expedition-leader, climber: climber })
)

;; Check if expedition is climbing in Alpinex network
(define-read-only (is-expedition-climbing (leader principal))
    (match (map-get? alpinex-expeditions leader)
        expedition-data (and (get climbing expedition-data) (not (get protocol-initiated expedition-data)))
        false
    )
)

;; Get leader metrics from Alpinex monitoring
(define-read-only (get-leader-metrics (leader principal))
    (map-get? alpinex-leader-metrics leader)
)

;; Get valid supply types supported by Alpinex
(define-read-only (get-valid-supply-types)
    VALID-SUPPLY-TYPES
)

;; Calculate time since last basecamp contact
(define-private (time-since-last-basecamp-contact (leader principal))
    (match (map-get? alpinex-leader-metrics leader)
        metrics-data (- block-height  (get last-basecamp-contact metrics-data))
        u0
    )
)