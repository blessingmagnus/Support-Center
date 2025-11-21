;; Support Ticket Management System Smart Contract
;; A comprehensive smart contract for managing customer support operations including
;; ticket creation, agent assignment, SLA tracking, escalations, and knowledge base management

;; Authorization and validation error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-TICKET-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-TICKET-ALREADY-CLOSED (err u103))
(define-constant ERR-AGENT-NOT-FOUND (err u104))
(define-constant ERR-INVALID-PRIORITY (err u105))
(define-constant ERR-TICKET-ALREADY-ASSIGNED (err u106))
(define-constant ERR-INVALID-RATING (err u107))
(define-constant ERR-TICKET-NOT-CLOSED (err u108))
(define-constant ERR-ALREADY-RATED (err u109))
(define-constant ERR-INVALID-ESCALATION (err u110))
(define-constant ERR-TICKET-NOT-ASSIGNED (err u111))
(define-constant ERR-NO-RESPONSE-YET (err u112))
(define-constant ERR-INVALID-RESPONSE-INDEX (err u113))
(define-constant ERR-INVALID-INPUT (err u114))

;; Contract administrator principal
(define-constant contract-owner tx-sender)

;; Ticket lifecycle status indicators
(define-constant status-open u1)
(define-constant status-in-progress u2)
(define-constant status-resolved u3)
(define-constant status-closed u4)

;; Ticket priority levels for SLA management
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Global counters for tracking entity creation
(define-data-var next-ticket-id uint u0)
(define-data-var next-agent-id uint u0)
(define-data-var next-article-id uint u0)

;; Core ticket information storage
(define-map support-tickets
    uint
    {
        customer-address: principal,
        assigned-agent: (optional principal),
        ticket-title: (string-ascii 100),
        ticket-description: (string-ascii 500),
        current-status: uint,
        priority-level: uint,
        creation-timestamp: uint,
        last-modified-timestamp: uint,
        resolution-timestamp: (optional uint),
        customer-satisfaction-rating: (optional uint)
    }
)

;; Support agent profile and performance metrics
(define-map support-agents
    principal
    {
        agent-identifier: uint,
        agent-full-name: (string-ascii 50),
        is-active-agent: bool,
        total-tickets-resolved: uint,
        cumulative-rating-average: uint,
        total-rating-count: uint
    }
)

;; Customer ticket history tracking
(define-map customer-ticket-history
    principal
    (list 100 uint)
)

;; Agent workload tracking
(define-map agent-assigned-tickets
    principal
    (list 100 uint)
)

;; Conversation thread storage for each ticket
(define-map ticket-conversation-thread
    uint
    (list 50 {
        message-author: principal,
        message-content: (string-ascii 500),
        message-timestamp: uint,
        is-agent-message: bool
    })
)

;; Escalation tracking for critical issues
(define-map ticket-escalation-records
    uint
    {
        escalated-ticket-id: uint,
        escalation-requestor: principal,
        escalation-justification: (string-ascii 300),
        escalation-timestamp: uint,
        is-escalation-resolved: bool,
        escalation-resolution-timestamp: (optional uint)
    }
)

;; Self-service knowledge base articles
(define-map knowledge-base-articles
    uint
    {
        unique-article-id: uint,
        article-title: (string-ascii 100),
        article-body: (string-ascii 1000),
        article-category: (string-ascii 50),
        author-principal: principal,
        publication-timestamp: uint,
        total-view-count: uint,
        helpful-vote-count: uint
    }
)

;; Service Level Agreement compliance tracking
(define-map ticket-sla-metrics
    uint
    {
        first-response-deadline: uint,
        final-resolution-deadline: uint,
        actual-first-response-time: (optional uint),
        is-sla-violated: bool
    }
)

;; Query ticket details by identifier
(define-read-only (fetch-ticket-details (ticket-identifier uint))
    (map-get? support-tickets ticket-identifier)
)

;; Query agent profile information
(define-read-only (fetch-agent-profile (agent-address principal))
    (map-get? support-agents agent-address)
)

;; Retrieve all tickets created by a customer
(define-read-only (fetch-customer-ticket-list (customer-address principal))
    (default-to (list) (map-get? customer-ticket-history customer-address))
)

;; Retrieve all tickets assigned to an agent
(define-read-only (fetch-agent-workload (agent-address principal))
    (default-to (list) (map-get? agent-assigned-tickets agent-address))
)

;; Get current ticket counter value
(define-read-only (fetch-total-ticket-count)
    (var-get next-ticket-id)
)

;; Verify if principal is registered agent
(define-read-only (verify-agent-status (principal-to-check principal))
    (is-some (map-get? support-agents principal-to-check))
)

;; Verify if principal is contract administrator
(define-read-only (verify-owner-privileges (caller-principal principal))
    (is-eq caller-principal contract-owner)
)

;; Retrieve complete conversation history for ticket
(define-read-only (fetch-ticket-conversation (ticket-identifier uint))
    (default-to (list) (map-get? ticket-conversation-thread ticket-identifier))
)

;; Retrieve escalation details for ticket
(define-read-only (fetch-escalation-details (ticket-identifier uint))
    (map-get? ticket-escalation-records ticket-identifier)
)

;; Retrieve knowledge base article content
(define-read-only (fetch-knowledge-article (article-identifier uint))
    (map-get? knowledge-base-articles article-identifier)
)

;; Retrieve SLA metrics for ticket
(define-read-only (fetch-sla-compliance-data (ticket-identifier uint))
    (map-get? ticket-sla-metrics ticket-identifier)
)

;; Get total knowledge base article count
(define-read-only (fetch-knowledge-base-count)
    (var-get next-article-id)
)

;; Validate ticket status value against allowed constants
(define-private (validate-status-value (status-code uint))
    (or (is-eq status-code status-open)
        (or (is-eq status-code status-in-progress)
            (or (is-eq status-code status-resolved)
                (is-eq status-code status-closed))))
)

;; Validate priority level against allowed constants
(define-private (validate-priority-value (priority-code uint))
    (or (is-eq priority-code priority-low)
        (or (is-eq priority-code priority-medium)
            (or (is-eq priority-code priority-high)
                (is-eq priority-code priority-critical))))
)

;; Ensure string input is not empty
(define-private (validate-non-empty-string (input-string (string-ascii 1000)))
    (> (len input-string) u0)
)

;; Validate agent name length constraints
(define-private (validate-agent-name (name-input (string-ascii 50)))
    (and (> (len name-input) u0) (<= (len name-input) u50))
)

;; Validate ticket title length constraints
(define-private (validate-ticket-title (title-input (string-ascii 100)))
    (and (> (len title-input) u0) (<= (len title-input) u100))
)

;; Validate ticket description length constraints
(define-private (validate-ticket-description (description-input (string-ascii 500)))
    (and (> (len description-input) u0) (<= (len description-input) u500))
)

;; Validate escalation reason length constraints
(define-private (validate-escalation-reason (reason-input (string-ascii 300)))
    (and (> (len reason-input) u0) (<= (len reason-input) u300))
)

;; Validate message content length constraints
(define-private (validate-message-content (message-input (string-ascii 500)))
    (and (> (len message-input) u0) (<= (len message-input) u500))
)

;; Validate article content length constraints
(define-private (validate-article-content (content-input (string-ascii 1000)))
    (and (> (len content-input) u0) (<= (len content-input) u1000))
)

;; Validate article category length constraints
(define-private (validate-article-category (category-input (string-ascii 50)))
    (and (> (len category-input) u0) (<= (len category-input) u50))
)

;; Associate ticket with customer's ticket history
(define-private (append-ticket-to-customer-history (customer-address principal) (ticket-identifier uint))
    (let ((existing-ticket-list (fetch-customer-ticket-list customer-address)))
        (map-set customer-ticket-history customer-address 
            (unwrap-panic (as-max-len? (append existing-ticket-list ticket-identifier) u100)))
    )
)

;; Associate ticket with agent's workload
(define-private (append-ticket-to-agent-workload (agent-address principal) (ticket-identifier uint))
    (let ((existing-ticket-list (fetch-agent-workload agent-address)))
        (map-set agent-assigned-tickets agent-address 
            (unwrap-panic (as-max-len? (append existing-ticket-list ticket-identifier) u100)))
    )
)

;; Calculate SLA deadlines based on ticket priority
(define-private (calculate-priority-based-deadlines (priority-code uint))
    (if (is-eq priority-code priority-critical)
        {response-hours: u6, resolution-hours: u24}
        (if (is-eq priority-code priority-high)
            {response-hours: u12, resolution-hours: u48}
            (if (is-eq priority-code priority-medium)
                {response-hours: u24, resolution-hours: u72}
                {response-hours: u48, resolution-hours: u120}
            )
        )
    )
)

;; Register new support agent in the system
(define-public (register-support-agent (agent-name (string-ascii 50)))
    (begin
        (asserts! (verify-owner-privileges tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-agent-name agent-name) ERR-INVALID-INPUT)
        (let ((new-agent-identifier (+ (var-get next-agent-id) u1)))
            (map-set support-agents tx-sender {
                agent-identifier: new-agent-identifier,
                agent-full-name: agent-name,
                is-active-agent: true,
                total-tickets-resolved: u0,
                cumulative-rating-average: u0,
                total-rating-count: u0
            })
            (var-set next-agent-id new-agent-identifier)
            (ok new-agent-identifier)
        )
    )
)

;; Create new support ticket with SLA initialization
(define-public (submit-support-ticket (ticket-title (string-ascii 100)) (ticket-description (string-ascii 500)) (priority-level uint))
    (begin
        (asserts! (validate-ticket-title ticket-title) ERR-INVALID-INPUT)
        (asserts! (validate-ticket-description ticket-description) ERR-INVALID-INPUT)
        (asserts! (validate-priority-value priority-level) ERR-INVALID-PRIORITY)
        (let ((new-ticket-identifier (+ (var-get next-ticket-id) u1))
              (sla-deadline-config (calculate-priority-based-deadlines priority-level)))
            (map-set support-tickets new-ticket-identifier {
                customer-address: tx-sender,
                assigned-agent: none,
                ticket-title: ticket-title,
                ticket-description: ticket-description,
                current-status: status-open,
                priority-level: priority-level,
                creation-timestamp: block-height,
                last-modified-timestamp: block-height,
                resolution-timestamp: none,
                customer-satisfaction-rating: none
            })
            (map-set ticket-sla-metrics new-ticket-identifier {
                first-response-deadline: (+ block-height (get response-hours sla-deadline-config)),
                final-resolution-deadline: (+ block-height (get resolution-hours sla-deadline-config)),
                actual-first-response-time: none,
                is-sla-violated: false
            })
            (append-ticket-to-customer-history tx-sender new-ticket-identifier)
            (var-set next-ticket-id new-ticket-identifier)
            (ok new-ticket-identifier)
        )
    )
)

;; Assign ticket to available support agent
(define-public (assign-ticket-to-agent (ticket-identifier uint) (agent-address principal))
    (let ((ticket-data (unwrap! (map-get? support-tickets ticket-identifier) ERR-TICKET-NOT-FOUND))
          (agent-profile (unwrap! (map-get? support-agents agent-address) ERR-AGENT-NOT-FOUND)))
        (asserts! (verify-owner-privileges tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none (get assigned-agent ticket-data)) ERR-TICKET-ALREADY-ASSIGNED)
        (asserts! (get is-active-agent agent-profile) ERR-AGENT-NOT-FOUND)
        (map-set support-tickets ticket-identifier (merge ticket-data {
            assigned-agent: (some agent-address),
            current-status: status-in-progress,
            last-modified-timestamp: block-height
        }))
        (append-ticket-to-agent-workload agent-address ticket-identifier)
        (ok true)
    )
)

;; Update ticket workflow status
(define-public (modify-ticket-status (ticket-identifier uint) (updated-status uint))
    (let ((ticket-data (unwrap! (map-get? support-tickets ticket-identifier) ERR-TICKET-NOT-FOUND)))
        (asserts! (validate-status-value updated-status) ERR-INVALID-STATUS)
        (asserts! (or (is-eq tx-sender (get customer-address ticket-data))
                      (is-eq (some tx-sender) (get assigned-agent ticket-data))
                      (verify-owner-privileges tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get current-status ticket-data) status-closed)) ERR-TICKET-ALREADY-CLOSED)
        (if (is-eq updated-status status-resolved)
            (map-set support-tickets ticket-identifier (merge ticket-data {
                current-status: updated-status,
                last-modified-timestamp: block-height,
                resolution-timestamp: (some block-height)
            }))
            (map-set support-tickets ticket-identifier (merge ticket-data {
                current-status: updated-status,
                last-modified-timestamp: block-height
            }))
        )
        (ok true)
    )
)

;; Finalize resolved ticket as closed
(define-public (finalize-ticket-closure (ticket-identifier uint))
    (let ((ticket-data (unwrap! (map-get? support-tickets ticket-identifier) ERR-TICKET-NOT-FOUND)))
        (asserts! (or (is-eq tx-sender (get customer-address ticket-data))
                      (verify-owner-privileges tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get current-status ticket-data) status-resolved) ERR-INVALID-STATUS)
        (map-set support-tickets ticket-identifier (merge ticket-data {
            current-status: status-closed,
            last-modified-timestamp: block-height
        }))
        (ok true)
    )
)

;; Submit customer satisfaction rating for closed ticket
(define-public (submit-ticket-rating (ticket-identifier uint) (satisfaction-rating uint))
    (let ((ticket-data (unwrap! (map-get? support-tickets ticket-identifier) ERR-TICKET-NOT-FOUND))
          (agent-address (unwrap! (get assigned-agent ticket-data) ERR-AGENT-NOT-FOUND))
          (agent-profile (unwrap! (map-get? support-agents agent-address) ERR-AGENT-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get customer-address ticket-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get current-status ticket-data) status-closed) ERR-TICKET-NOT-CLOSED)
        (asserts! (is-none (get customer-satisfaction-rating ticket-data)) ERR-ALREADY-RATED)
        (asserts! (and (>= satisfaction-rating u1) (<= satisfaction-rating u5)) ERR-INVALID-RATING)
        (let ((updated-rating-count (+ (get total-rating-count agent-profile) u1))
              (recalculated-average (/ (+ (* (get cumulative-rating-average agent-profile) (get total-rating-count agent-profile)) satisfaction-rating) updated-rating-count)))
            (map-set support-tickets ticket-identifier (merge ticket-data {
                customer-satisfaction-rating: (some satisfaction-rating),
                last-modified-timestamp: block-height
            }))
            (map-set support-agents agent-address (merge agent-profile {
                total-tickets-resolved: (+ (get total-tickets-resolved agent-profile) u1),
                cumulative-rating-average: recalculated-average,
                total-rating-count: updated-rating-count
            }))
            (ok true)
        )
    )
)

;; Enable or disable agent availability
(define-public (toggle-agent-availability (agent-address principal))
    (let ((agent-profile (unwrap! (map-get? support-agents agent-address) ERR-AGENT-NOT-FOUND)))
        (asserts! (verify-owner-privileges tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-standard agent-address) ERR-INVALID-INPUT)
        (map-set support-agents agent-address (merge agent-profile {
            is-active-agent: (not (get is-active-agent agent-profile))
        }))
        (ok true)
    )
)

;; Adjust ticket priority level
(define-public (adjust-ticket-priority (ticket-identifier uint) (updated-priority uint))
    (let ((ticket-data (unwrap! (map-get? support-tickets ticket-identifier) ERR-TICKET-NOT-FOUND)))
        (asserts! (validate-priority-value updated-priority) ERR-INVALID-PRIORITY)
        (asserts! (or (verify-owner-privileges tx-sender)
                      (is-eq (some tx-sender) (get assigned-agent ticket-data))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get current-status ticket-data) status-closed)) ERR-TICKET-ALREADY-CLOSED)
        (map-set support-tickets ticket-identifier (merge ticket-data {
            priority-level: updated-priority,
            last-modified-timestamp: block-height
        }))
        (ok true)
    )
)

;; Add message to ticket conversation thread
(define-public (append-conversation-message (ticket-identifier uint) (message-text (string-ascii 500)))
    (let ((ticket-data (unwrap! (map-get? support-tickets ticket-identifier) ERR-TICKET-NOT-FOUND))
          (existing-conversation (fetch-ticket-conversation ticket-identifier))
          (is-sender-agent (verify-agent-status tx-sender))
          (sla-tracking (unwrap! (map-get? ticket-sla-metrics ticket-identifier) ERR-TICKET-NOT-FOUND)))
        (asserts! (validate-message-content message-text) ERR-INVALID-INPUT)
        (asserts! (or (is-eq tx-sender (get customer-address ticket-data))
                      (is-eq (some tx-sender) (get assigned-agent ticket-data))
                      (verify-owner-privileges tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get current-status ticket-data) status-closed)) ERR-TICKET-ALREADY-CLOSED)
        (let ((new-message-entry {
                message-author: tx-sender,
                message-content: message-text,
                message-timestamp: block-height,
                is-agent-message: is-sender-agent
              }))
            (map-set ticket-conversation-thread ticket-identifier 
                (unwrap-panic (as-max-len? (append existing-conversation new-message-entry) u50)))
            (if (and is-sender-agent (is-none (get actual-first-response-time sla-tracking)))
                (map-set ticket-sla-metrics ticket-identifier (merge sla-tracking {
                    actual-first-response-time: (some block-height),
                    is-sla-violated: (> block-height (get first-response-deadline sla-tracking))
                }))
                true
            )
            (ok true)
        )
    )
)

;; Escalate ticket to management level
(define-public (initiate-ticket-escalation (ticket-identifier uint) (escalation-reason (string-ascii 300)))
    (let ((ticket-data (unwrap! (map-get? support-tickets ticket-identifier) ERR-TICKET-NOT-FOUND))
          (existing-escalation (map-get? ticket-escalation-records ticket-identifier)))
        (asserts! (validate-escalation-reason escalation-reason) ERR-INVALID-INPUT)
        (asserts! (is-none existing-escalation) ERR-INVALID-ESCALATION)
        (asserts! (or (is-eq tx-sender (get customer-address ticket-data))
                      (is-eq (some tx-sender) (get assigned-agent ticket-data))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-some (get assigned-agent ticket-data)) ERR-TICKET-NOT-ASSIGNED)
        (asserts! (not (is-eq (get current-status ticket-data) status-closed)) ERR-TICKET-ALREADY-CLOSED)
        (map-set ticket-escalation-records ticket-identifier {
            escalated-ticket-id: ticket-identifier,
            escalation-requestor: tx-sender,
            escalation-justification: escalation-reason,
            escalation-timestamp: block-height,
            is-escalation-resolved: false,
            escalation-resolution-timestamp: none
        })
        (map-set support-tickets ticket-identifier (merge ticket-data {
            priority-level: priority-critical,
            last-modified-timestamp: block-height
        }))
        (ok true)
    )
)

;; Mark escalation as resolved by management
(define-public (resolve-ticket-escalation (ticket-identifier uint))
    (let ((escalation-record (unwrap! (map-get? ticket-escalation-records ticket-identifier) ERR-TICKET-NOT-FOUND)))
        (asserts! (verify-owner-privileges tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (get is-escalation-resolved escalation-record)) ERR-INVALID-ESCALATION)
        (map-set ticket-escalation-records ticket-identifier (merge escalation-record {
            is-escalation-resolved: true,
            escalation-resolution-timestamp: (some block-height)
        }))
        (ok true)
    )
)

;; Publish new knowledge base article
(define-public (publish-knowledge-article (article-title (string-ascii 100)) (article-content (string-ascii 1000)) (article-category (string-ascii 50)))
    (begin
        (asserts! (or (verify-agent-status tx-sender) (verify-owner-privileges tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-ticket-title article-title) ERR-INVALID-INPUT)
        (asserts! (validate-article-content article-content) ERR-INVALID-INPUT)
        (asserts! (validate-article-category article-category) ERR-INVALID-INPUT)
        (let ((new-article-identifier (+ (var-get next-article-id) u1)))
            (map-set knowledge-base-articles new-article-identifier {
                unique-article-id: new-article-identifier,
                article-title: article-title,
                article-body: article-content,
                article-category: article-category,
                author-principal: tx-sender,
                publication-timestamp: block-height,
                total-view-count: u0,
                helpful-vote-count: u0
            })
            (var-set next-article-id new-article-identifier)
            (ok new-article-identifier)
        )
    )
)

;; Track article view analytics
(define-public (record-article-view (article-identifier uint))
    (let ((article-data (unwrap! (map-get? knowledge-base-articles article-identifier) ERR-TICKET-NOT-FOUND)))
        (asserts! (> article-identifier u0) ERR-INVALID-INPUT)
        (asserts! (<= article-identifier (var-get next-article-id)) ERR-TICKET-NOT-FOUND)
        (map-set knowledge-base-articles article-identifier (merge article-data {
            total-view-count: (+ (get total-view-count article-data) u1)
        }))
        (ok true)
    )
)

;; Record helpful vote for article
(define-public (vote-article-helpful (article-identifier uint))
    (let ((article-data (unwrap! (map-get? knowledge-base-articles article-identifier) ERR-TICKET-NOT-FOUND)))
        (asserts! (> article-identifier u0) ERR-INVALID-INPUT)
        (asserts! (<= article-identifier (var-get next-article-id)) ERR-TICKET-NOT-FOUND)
        (map-set knowledge-base-articles article-identifier (merge article-data {
            helpful-vote-count: (+ (get helpful-vote-count article-data) u1)
        }))
        (ok true)
    )
)

;; Evaluate and update SLA breach status
(define-public (evaluate-sla-compliance (ticket-identifier uint))
    (let ((ticket-data (unwrap! (map-get? support-tickets ticket-identifier) ERR-TICKET-NOT-FOUND))
          (sla-tracking (unwrap! (map-get? ticket-sla-metrics ticket-identifier) ERR-TICKET-NOT-FOUND)))
        (if (and (not (is-eq (get current-status ticket-data) status-closed))
                 (> block-height (get final-resolution-deadline sla-tracking)))
            (begin
                (map-set ticket-sla-metrics ticket-identifier (merge sla-tracking {
                    is-sla-violated: true
                }))
                (ok true)
            )
            (ok false)
        )
    )
)