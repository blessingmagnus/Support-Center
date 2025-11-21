# Support Ticket Management System

A comprehensive Clarity smart contract for managing customer support operations on the Stacks blockchain.

## Overview

This smart contract provides a complete ticketing system with features including ticket creation, agent assignment, SLA tracking, escalations, conversation threads, and a knowledge base for self-service support.

## Features

### Ticket Management
- Create support tickets with titles, descriptions, and priority levels
- Track ticket lifecycle through open, in-progress, resolved, and closed statuses
- Maintain conversation threads for each ticket
- Record customer satisfaction ratings

### Agent Management
- Register support agents with performance tracking
- Assign tickets to available agents
- Track agent workload and performance metrics
- Toggle agent availability status

### Priority Levels
- Low (priority-low: u1)
- Medium (priority-medium: u2)
- High (priority-high: u3)
- Critical (priority-critical: u4)

### SLA Management
- Automatic SLA deadline calculation based on priority
- Track first response and resolution times
- Monitor SLA compliance and violations

Priority-based SLA targets:
- Critical: 6 hour response, 24 hour resolution
- High: 12 hour response, 48 hour resolution
- Medium: 24 hour response, 72 hour resolution
- Low: 48 hour response, 120 hour resolution

### Escalation System
- Escalate tickets to management level
- Automatic priority upgrade to critical
- Track escalation status and resolution

### Knowledge Base
- Publish self-service articles
- Categorize articles for organization
- Track views and helpful votes
- Enable customer self-service

## Public Functions

### Agent Registration
```clarity
(register-support-agent (agent-name (string-ascii 50)))
```
Register a new support agent. Requires contract owner privileges.

### Ticket Operations
```clarity
(submit-support-ticket (ticket-title (string-ascii 100)) 
                       (ticket-description (string-ascii 500)) 
                       (priority-level uint))
```
Create a new support ticket. Available to all users.

```clarity
(assign-ticket-to-agent (ticket-identifier uint) (agent-address principal))
```
Assign a ticket to an available agent. Requires contract owner privileges.

```clarity
(modify-ticket-status (ticket-identifier uint) (updated-status uint))
```
Update ticket status. Available to customer, assigned agent, or contract owner.

```clarity
(finalize-ticket-closure (ticket-identifier uint))
```
Close a resolved ticket. Available to customer or contract owner.

```clarity
(submit-ticket-rating (ticket-identifier uint) (satisfaction-rating uint))
```
Rate closed ticket (1-5 scale). Available to ticket creator only.

### Priority Management
```clarity
(adjust-ticket-priority (ticket-identifier uint) (updated-priority uint))
```
Change ticket priority level. Available to contract owner or assigned agent.

### Conversation Management
```clarity
(append-conversation-message (ticket-identifier uint) 
                            (message-text (string-ascii 500)))
```
Add message to ticket thread. Available to customer, assigned agent, or contract owner.

### Escalation Functions
```clarity
(initiate-ticket-escalation (ticket-identifier uint) 
                           (escalation-reason (string-ascii 300)))
```
Escalate ticket to management. Available to customer or assigned agent.

```clarity
(resolve-ticket-escalation (ticket-identifier uint))
```
Mark escalation as resolved. Requires contract owner privileges.

### Knowledge Base Functions
```clarity
(publish-knowledge-article (article-title (string-ascii 100)) 
                          (article-content (string-ascii 1000)) 
                          (article-category (string-ascii 50)))
```
Create knowledge base article. Available to agents and contract owner.

```clarity
(record-article-view (article-identifier uint))
```
Track article views for analytics.

```clarity
(vote-article-helpful (article-identifier uint))
```
Vote article as helpful.

### SLA Functions
```clarity
(evaluate-sla-compliance (ticket-identifier uint))
```
Check and update SLA violation status for a ticket.

## Read-Only Functions

### Query Functions
- `fetch-ticket-details` - Get complete ticket information
- `fetch-agent-profile` - Get agent profile and metrics
- `fetch-customer-ticket-list` - Get all tickets for a customer
- `fetch-agent-workload` - Get all tickets assigned to an agent
- `fetch-ticket-conversation` - Get conversation thread for a ticket
- `fetch-escalation-details` - Get escalation information
- `fetch-knowledge-article` - Get knowledge base article content
- `fetch-sla-compliance-data` - Get SLA metrics for a ticket
- `fetch-total-ticket-count` - Get total number of tickets created
- `fetch-knowledge-base-count` - Get total number of articles

### Verification Functions
- `verify-agent-status` - Check if principal is registered agent
- `verify-owner-privileges` - Check if principal is contract owner

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (u100): Caller lacks required permissions
- ERR-TICKET-NOT-FOUND (u101): Ticket ID does not exist
- ERR-INVALID-STATUS (u102): Invalid status value provided
- ERR-TICKET-ALREADY-CLOSED (u103): Operation not allowed on closed ticket
- ERR-AGENT-NOT-FOUND (u104): Agent principal not registered
- ERR-INVALID-PRIORITY (u105): Invalid priority level
- ERR-TICKET-ALREADY-ASSIGNED (u106): Ticket already has assigned agent
- ERR-INVALID-RATING (u107): Rating must be between 1-5
- ERR-TICKET-NOT-CLOSED (u108): Operation requires closed ticket
- ERR-ALREADY-RATED (u109): Ticket already has rating
- ERR-INVALID-ESCALATION (u110): Invalid escalation operation
- ERR-TICKET-NOT-ASSIGNED (u111): Ticket must be assigned to escalate
- ERR-NO-RESPONSE-YET (u112): No agent responses recorded
- ERR-INVALID-RESPONSE-INDEX (u113): Response index out of bounds
- ERR-INVALID-INPUT (u114): Input validation failed

## Data Structures

### Ticket
- customer-address: principal
- assigned-agent: optional principal
- ticket-title: string-ascii 100
- ticket-description: string-ascii 500
- current-status: uint
- priority-level: uint
- creation-timestamp: uint
- last-modified-timestamp: uint
- resolution-timestamp: optional uint
- customer-satisfaction-rating: optional uint

### Agent Profile
- agent-identifier: uint
- agent-full-name: string-ascii 50
- is-active-agent: bool
- total-tickets-resolved: uint
- cumulative-rating-average: uint
- total-rating-count: uint

### Conversation Message
- message-author: principal
- message-content: string-ascii 500
- message-timestamp: uint
- is-agent-message: bool

### Escalation Record
- escalated-ticket-id: uint
- escalation-requestor: principal
- escalation-justification: string-ascii 300
- escalation-timestamp: uint
- is-escalation-resolved: bool
- escalation-resolution-timestamp: optional uint

### Knowledge Article
- unique-article-id: uint
- article-title: string-ascii 100
- article-body: string-ascii 1000
- article-category: string-ascii 50
- author-principal: principal
- publication-timestamp: uint
- total-view-count: uint
- helpful-vote-count: uint

### SLA Metrics
- first-response-deadline: uint
- final-resolution-deadline: uint
- actual-first-response-time: optional uint
- is-sla-violated: bool

## Usage Examples

### Creating a Ticket
```clarity
(contract-call? .support-system submit-support-ticket 
  "Login Issue" 
  "Unable to access my account after password reset" 
  u2)
```

### Assigning to Agent
```clarity
(contract-call? .support-system assign-ticket-to-agent 
  u1 
  'ST1AGENT123...)
```

### Adding Response
```clarity
(contract-call? .support-system append-conversation-message 
  u1 
  "We are investigating this issue. Please check your email.")
```

### Escalating Ticket
```clarity
(contract-call? .support-system initiate-ticket-escalation 
  u1 
  "Customer reports critical business impact")
```