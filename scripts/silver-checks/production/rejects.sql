-- Rejects per rule per day: the days in each rejects table's newest 90 (the longest settling window)
-- whose count for a rule is over 5 times its median over the 28 built days before (a day with rows
-- accepted or rejected), a day with no reject counting 0 (a median of 0 is read as 1, so one stray reject is not a spike), with the defect
-- and the names most of them carry. Format: see run.sh. A REGISTER, never a DIFF: a rule rejecting
-- what it should is not a silver defect, but a new kind of source defect at normal volume is read
-- here, and its rows' one name (a receiver, a transmitter) says where it came from.

WITH (SELECT greatest((SELECT toDate(max(timestamp)) FROM wspr.silver), (SELECT toDate(max(timestamp)) FROM wspr.silver_rejects))) AS last,
     days AS (SELECT DISTINCT toDate(timestamp) AS day FROM wspr.silver WHERE timestamp >= toDateTime(last - 118, 'UTC')
              UNION DISTINCT SELECT DISTINCT toDate(timestamp) FROM wspr.silver_rejects WHERE timestamp >= toDateTime(last - 118, 'UTC')),
     c AS (SELECT rule, toDate(timestamp) AS day, count() AS n FROM wspr.silver_rejects WHERE timestamp >= toDateTime(last - 118, 'UTC') GROUP BY rule, day),
     g AS (SELECT r.rule AS rule, days.day AS day, ifNull(c.n, 0) AS n
           FROM (SELECT DISTINCT rule FROM c) AS r CROSS JOIN days
           ALL LEFT JOIN c ON c.rule = r.rule AND c.day = days.day SETTINGS join_use_nulls = 1),
     f AS (SELECT rule, day, n, quantileExact(0.5)(n) OVER (PARTITION BY rule ORDER BY day ROWS BETWEEN 28 PRECEDING AND 1 PRECEDING) AS med FROM g),
     s AS (SELECT rule, day, n, med FROM f WHERE day >= last - 90 AND n > 5 * greatest(med, 1)),
     top AS (SELECT rule, toDate(timestamp) AS day, concat(topK(1)(toString(rx_call))[1], ' / ', topK(1)(toString(tx_call))[1]) AS who, max(defect) AS what
             FROM wspr.silver_rejects WHERE (rule, toDate(timestamp)) IN (SELECT rule, day FROM s) GROUP BY rule, day)
SELECT 'wspr.silver_rejects', 'days over 5x their 28-day median (rule day rows/median defect, most common receiver / transmitter)',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(s.rule, ' ', toString(s.day), ' ', toString(s.n), '/', toString(s.med), ' ', top.what, ', ', top.who)), '; ')), ''
FROM (SELECT * FROM s ORDER BY day, rule) AS s ALL LEFT JOIN top ON top.rule = s.rule AND top.day = s.day;

WITH (SELECT greatest((SELECT toDate(max(time)) FROM wspr.wsprdaemon_silver), (SELECT toDate(max(time)) FROM wspr.wsprdaemon_silver_rejects))) AS last,
     days AS (SELECT DISTINCT toDate(time) AS day FROM wspr.wsprdaemon_silver WHERE time >= toDateTime(last - 118, 'UTC')
              UNION DISTINCT SELECT DISTINCT toDate(time) FROM wspr.wsprdaemon_silver_rejects WHERE time >= toDateTime(last - 118, 'UTC')),
     c AS (SELECT rule, toDate(time) AS day, count() AS n FROM wspr.wsprdaemon_silver_rejects WHERE time >= toDateTime(last - 118, 'UTC') GROUP BY rule, day),
     g AS (SELECT r.rule AS rule, days.day AS day, ifNull(c.n, 0) AS n
           FROM (SELECT DISTINCT rule FROM c) AS r CROSS JOIN days
           ALL LEFT JOIN c ON c.rule = r.rule AND c.day = days.day SETTINGS join_use_nulls = 1),
     f AS (SELECT rule, day, n, quantileExact(0.5)(n) OVER (PARTITION BY rule ORDER BY day ROWS BETWEEN 28 PRECEDING AND 1 PRECEDING) AS med FROM g),
     s AS (SELECT rule, day, n, med FROM f WHERE day >= last - 90 AND n > 5 * greatest(med, 1)),
     top AS (SELECT rule, toDate(time) AS day, concat(topK(1)(toString(rx_sign))[1], ' / ', topK(1)(toString(tx_sign))[1]) AS who, max(defect) AS what
             FROM wspr.wsprdaemon_silver_rejects WHERE (rule, toDate(time)) IN (SELECT rule, day FROM s) GROUP BY rule, day)
SELECT 'wspr.wsprdaemon_silver_rejects', 'days over 5x their 28-day median (rule day rows/median defect, most common receiver / transmitter)',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(s.rule, ' ', toString(s.day), ' ', toString(s.n), '/', toString(s.med), ' ', top.what, ', ', top.who)), '; ')), ''
FROM (SELECT * FROM s ORDER BY day, rule) AS s ALL LEFT JOIN top ON top.rule = s.rule AND top.day = s.day;

WITH (SELECT greatest((SELECT toDate(max(time)) FROM wspr.wsprdaemon_noise_silver), (SELECT toDate(max(time)) FROM wspr.wsprdaemon_noise_silver_rejects))) AS last,
     days AS (SELECT DISTINCT toDate(time) AS day FROM wspr.wsprdaemon_noise_silver WHERE time >= toDateTime(last - 118, 'UTC')
              UNION DISTINCT SELECT DISTINCT toDate(time) FROM wspr.wsprdaemon_noise_silver_rejects WHERE time >= toDateTime(last - 118, 'UTC')),
     c AS (SELECT rule, toDate(time) AS day, count() AS n FROM wspr.wsprdaemon_noise_silver_rejects WHERE time >= toDateTime(last - 118, 'UTC') GROUP BY rule, day),
     g AS (SELECT r.rule AS rule, days.day AS day, ifNull(c.n, 0) AS n
           FROM (SELECT DISTINCT rule FROM c) AS r CROSS JOIN days
           ALL LEFT JOIN c ON c.rule = r.rule AND c.day = days.day SETTINGS join_use_nulls = 1),
     f AS (SELECT rule, day, n, quantileExact(0.5)(n) OVER (PARTITION BY rule ORDER BY day ROWS BETWEEN 28 PRECEDING AND 1 PRECEDING) AS med FROM g),
     s AS (SELECT rule, day, n, med FROM f WHERE day >= last - 90 AND n > 5 * greatest(med, 1)),
     top AS (SELECT rule, toDate(time) AS day, concat(topK(1)(toString(site))[1], ' ', topK(1)(toString(receiver))[1]) AS who, max(defect) AS what
             FROM wspr.wsprdaemon_noise_silver_rejects WHERE (rule, toDate(time)) IN (SELECT rule, day FROM s) GROUP BY rule, day)
SELECT 'wspr.wsprdaemon_noise_silver_rejects', 'days over 5x their 28-day median (rule day rows/median defect, most common site and receiver)',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(s.rule, ' ', toString(s.day), ' ', toString(s.n), '/', toString(s.med), ' ', top.what, ', ', top.who)), '; ')), ''
FROM (SELECT * FROM s ORDER BY day, rule) AS s ALL LEFT JOIN top ON top.rule = s.rule AND top.day = s.day;
