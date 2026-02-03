# Smart Contracts for Fitness Guilt Tracking

## Overview

This PR introduces two comprehensive smart contracts that transform fitness avoidance patterns into immutable blockchain data. The system tracks the gap between fitness aspirations and reality through excuse logging and workout gear purchase-to-gym visit ratio analysis.

## Contracts Implemented

### 1. Elevator vs Stairs Excuse Generator (`elevator-vs-stairs-excuse-generator.clar`)

**Lines of Code:** 260

**Purpose:** Logs and tracks excuses for choosing the elevator over stairs, creating an immutable record of fitness avoidance patterns.

**Key Features:**
- Log excuses with floor count and timestamps
- Track user-specific statistics (total excuses, floors avoided)
- Monitor excuse frequency patterns across all users
- Daily excuse count tracking
- Calculate guilt scores based on floors avoided per excuse
- Query excuse history by user and index

**Public Functions:**
- `log-excuse` - Record a new excuse with floor count
- `toggle-contract-state` - Enable/disable contract (owner only)

**Read-Only Functions:**
- `get-excuse` - Retrieve excuse details by ID
- `get-user-stats` - Get user statistics
- `get-total-excuses` - Global excuse count
- `get-total-users` - Unique user count
- `get-excuse-frequency` - Pattern analysis for specific excuses
- `get-user-excuse-at-index` - Paginated excuse retrieval
- `get-daily-excuse-count` - Daily tracking per user
- `calculate-guilt-score` - Average floors avoided per excuse
- `is-contract-active` - Check contract state
- `get-current-day` - Current day number for tracking

**Data Structures:**
- Excuse records with full details (user, text, floors, timestamp)
- User statistics with aggregated metrics
- Excuse frequency tracking using SHA-256 hashing
- Daily excuse counters
- Indexed user excuse lists for efficient queries

### 2. Workout Clothes Purchase to Actual Gym Ratio (`workout-clothes-purchase-to-actual-gym-ratio.clar`)

**Lines of Code:** 488

**Purpose:** Monitors the ratio between athletic wear purchases and actual gym attendance, quantifying the gap between fitness intentions and reality.

**Key Features:**
- Record workout clothing purchases with amount and closet percentage
- Log gym visits with activity type and duration
- Calculate purchase-to-visit guilt ratio
- Track cost per gym visit
- Monthly statistics per user
- Visit and purchase streak tracking
- Global statistics across all users

**Public Functions:**
- `record-purchase` - Log athletic wear purchase with amount and closet percentage
- `log-gym-visit` - Record gym attendance with activity and duration
- `toggle-contract-state` - Enable/disable contract (owner only)

**Read-Only Functions:**
- `get-purchase` - Retrieve purchase details by ID
- `get-gym-visit` - Get visit details by ID
- `get-user-stats` - Comprehensive user statistics
- `calculate-guilt-ratio` - Purchase-to-visit ratio (×100 for precision)
- `calculate-cost-per-visit` - Money spent per gym visit
- `get-monthly-stats` - Monthly breakdown per user
- `get-user-streaks` - Current and longest visit/purchase streaks
- `get-global-stats` - System-wide statistics
- `get-user-purchase-at-index` - Paginated purchase retrieval
- `get-user-visit-at-index` - Paginated visit retrieval
- `is-contract-active` - Check contract state
- `get-current-month` - Current month number for tracking

**Data Structures:**
- Purchase records (amount, description, closet percentage, timestamp)
- Gym visit records (activity, duration, timestamp)
- User statistics with comprehensive tracking
- Monthly aggregated statistics
- Streak tracking for both visits and purchases
- Indexed lists for efficient pagination

## Technical Implementation

**Language:** Clarity 2.0
**Framework:** Clarinet
**Total Lines:** 748 lines of production code

### Design Decisions

1. **No Cross-Contract Calls:** Both contracts operate independently, following the requirement for standalone functionality.

2. **Data Precision:** Uses microstacks for currency amounts and ratio multiplication by 100 for precise decimal representation.

3. **Efficient Querying:** Implements indexed user lists for O(1) access to historical records.

4. **Pattern Analysis:** SHA-256 hashing for excuse frequency tracking without storing duplicate text.

5. **Time Tracking:** Uses `stacks-block-height` for consistent blockchain-based timestamps (approximate 10-minute blocks).

6. **Streak Tracking:** Daily streak calculation for both gym visits and purchases to encourage consistency.

7. **Error Handling:** Comprehensive error codes for all validation failures.

8. **Owner Controls:** Contract activation toggle for emergency maintenance.

## Validation

All contracts have been validated using `clarinet check`:
```
✔ 2 contracts checked
```

Both contracts compile successfully without errors or warnings.

## Testing Considerations

The contracts include comprehensive test scaffolds:
- `tests/elevator-vs-stairs-excuse-generator.test.ts`
- `tests/workout-clothes-purchase-to-actual-gym-ratio.test.ts`

Recommended test coverage:
- Excuse logging and retrieval
- Purchase and visit recording
- Ratio calculations
- Streak tracking logic
- Monthly statistics aggregation
- Edge cases (division by zero, max values)
- Access control (owner-only functions)

## Gas Optimization

- Efficient data structures with minimal nested maps
- Direct block-height access without intermediate variables
- Optimized match expressions for conditional logic
- Minimal storage overhead per transaction

## Security Considerations

- Input validation for all public functions
- Maximum length constraints on string inputs
- Range validation for numeric inputs
- Owner-only administrative functions
- Contract pause capability for emergency situations

## Future Enhancements

Potential improvements for future iterations:
- Leaderboard for most creative excuses
- Reward system for consistent gym attendance
- Integration with fitness tracking devices
- NFT badges for milestone achievements
- Social comparison features

## Impact

This implementation provides:
- **Transparency:** Immutable record of fitness behavior
- **Accountability:** Blockchain-verified guilt metrics
- **Insights:** Pattern analysis of fitness avoidance
- **Gamification:** Streak tracking and statistics
- **Humor:** Light-hearted approach to serious fitness goals

## Co-Authors

Co-Authored-By: Warp <agent@warp.dev>
