# Daily login calendar integration

The server-side `award_daily_login_xp()` uses `profiles.timezone` and falls back to UTC. The client now reads that same saved timezone before choosing the weekday reward and querying the matching wallet transaction.

`src/lib/dailyLoginCalendar.ts` computes local calendar-day UTC boundaries using IANA timezone rules, including 23/25-hour daylight-saving days. Both the initial reward status read and the post-claim confirmation use the identical interval. The server remains authoritative for claim eligibility; client calendar logic only selects the display amount and confirms the persisted transaction.

If the profile timezone read fails, the reward status flow fails closed and shows the existing load error rather than silently using a different timezone.
