-- wspr.silver RULE-1 and wspr.wsprdaemon_silver RULE-1: a new balloon-list version reaches silver only
-- through a full rebuild, never an incremental run. Parameters: built, the list version the silver was
-- last built from (0: never built); list_version, the version this build reads; run, 'full' (every year,
-- rebuild all) or 'incremental'. Gives 1 when the build is refused, 0 when it may go on.
SELECT toUInt8({run:String} = 'incremental' AND {built:UInt32} != 0 AND {built:UInt32} != {list_version:UInt32}) AS refused
