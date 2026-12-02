


EXEC sp_load_fact_inventory_with_provision_aging
EXEC fact_inventory_with_provision_aging_update
EXEC sp_load_fact_inventory_historical

-- checks latest month in final table and remove the same before uploading the new one

select distinct finyear, month
from fact_inventory_historical
where finyear = '2026-27'

delete 
from fact_inventory_historical
where finyear = '2026-27'
and month = 'NOV'

-- checks latest month from SIPBIAE03 server

select distinct FinYear1, Month from 
Fact_StockProgressionSku where FinYear1 = '2026-27'

delete 
from Fact_StockProgressionSku
where FinYear1 = '2026-27'
and Month = 'Nov'


-- check if last month is now included.
select DISTINCT finyear, month
from fact_inventory_historical 
where finyear = '2026-27'


