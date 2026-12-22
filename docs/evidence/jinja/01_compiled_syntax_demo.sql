




-- double braces print a value:  target is dev, double the minimum is 40
select
    'dev-like' as environment,
    -- if / elif / else: picks one branch at compile time
     'medium'  as size_label,
    -- for loop with loop.index and loop.last: no trailing comma after the last column
    
    count_if(status = 'placed') as n_placed,   -- column 1 of 3
    
    count_if(status = 'shipped') as n_shipped,   -- column 2 of 3
    
    count_if(status = 'cancelled') as n_cancelled   -- column 3 of 3
    
from DBT_LAB.ANALYTICS.stg_orders

-- whitespace control: the same loop, with a dash inside the tags trimming the blank lines
placed, shipped, cancelled