-- Rejects per rule per day: the days in each rejects table's newest 90 (the longest settling window)
-- whose count for a rule is over 5 times its median over the 28 days before, with the name most of
-- them carry. Format: see run.sh. A REGISTER, never a DIFF: a rule rejecting what it should is not a
-- silver defect, but a new kind of source defect at normal volume is read here, and its rows' one name
-- (a receiver, a transmitter) says where it came from.
WITH d AS (SELECT rule, toDate(timestamp) AS day, count() AS n FROM wspr.silver_rejects GROUP BY rule, day),
     f AS (SELECT rule, day, n, quantileExact(0.5)(n) OVER (PARTITION BY rule ORDER BY day RANGE BETWEEN 28 PRECEDING AND 1 PRECEDING) AS med FROM d),
     s AS (SELECT rule, day, n, med FROM f WHERE day >= (SELECT max(day) FROM d) - 90 AND n > 5 * med),
     top AS (SELECT rule, toDate(timestamp) AS day, concat(topK(1)(toString(rx_call))[1], ' / ', topK(1)(toString(tx_call))[1]) AS who, max(defect) AS what
             FROM wspr.silver_rejects WHERE (rule, toDate(timestamp)) IN (SELECT rule, day FROM s) GROUP BY rule, day)
SELECT 'wspr.silver_rejects', 'days over 5x their 28-day median (rule day rows/median defect, most common receiver / transmitter)',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(s.rule, ' ', toString(s.day), ' ', toString(s.n), '/', toString(s.med), ' ', top.what, ', ', top.who)), '; ')), ''
FROM (SELECT * FROM s ORDER BY day, rule) AS s ALL LEFT JOIN top ON top.rule = s.rule AND top.day = s.day;

WITH d AS (SELECT rule, toDate(time) AS day, count() AS n FROM wspr.wsprdaemon_silver_rejects GROUP BY rule, day),
     f AS (SELECT rule, day, n, quantileExact(0.5)(n) OVER (PARTITION BY rule ORDER BY day RANGE BETWEEN 28 PRECEDING AND 1 PRECEDING) AS med FROM d),
     s AS (SELECT rule, day, n, med FROM f WHERE day >= (SELECT max(day) FROM d) - 90 AND n > 5 * med),
     top AS (SELECT rule, toDate(time) AS day, concat(topK(1)(toString(rx_sign))[1], ' / ', topK(1)(toString(tx_sign))[1]) AS who, max(defect) AS what
             FROM wspr.wsprdaemon_silver_rejects WHERE (rule, toDate(time)) IN (SELECT rule, day FROM s) GROUP BY rule, day)
SELECT 'wspr.wsprdaemon_silver_rejects', 'days over 5x their 28-day median (rule day rows/median defect, most common receiver / transmitter)',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(s.rule, ' ', toString(s.day), ' ', toString(s.n), '/', toString(s.med), ' ', top.what, ', ', top.who)), '; ')), ''
FROM (SELECT * FROM s ORDER BY day, rule) AS s ALL LEFT JOIN top ON top.rule = s.rule AND top.day = s.day;

WITH d AS (SELECT rule, toDate(time) AS day, count() AS n FROM wspr.wsprdaemon_noise_silver_rejects GROUP BY rule, day),
     f AS (SELECT rule, day, n, quantileExact(0.5)(n) OVER (PARTITION BY rule ORDER BY day RANGE BETWEEN 28 PRECEDING AND 1 PRECEDING) AS med FROM d),
     s AS (SELECT rule, day, n, med FROM f WHERE day >= (SELECT max(day) FROM d) - 90 AND n > 5 * med),
     top AS (SELECT rule, toDate(time) AS day, topK(1)(concat(toString(site), ' ', toString(receiver)))[1] AS who, max(defect) AS what
             FROM wspr.wsprdaemon_noise_silver_rejects WHERE (rule, toDate(time)) IN (SELECT rule, day FROM s) GROUP BY rule, day)
SELECT 'wspr.wsprdaemon_noise_silver_rejects', 'days over 5x their 28-day median (rule day rows/median defect, top site receiver)',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(s.rule, ' ', toString(s.day), ' ', toString(s.n), '/', toString(s.med), ' ', top.what, ', ', top.who)), '; ')), ''
FROM (SELECT * FROM s ORDER BY day, rule) AS s ALL LEFT JOIN top ON top.rule = s.rule AND top.day = s.day;
