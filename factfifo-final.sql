
use Lakehouse_Presentation

-- creates view table that can then be left joined with fact_inventory to complete stock and provision picture.

; WITH factfifo_agg_1 as (
        select 
            a.*,
            (a.qtyoh * a.ageindays) totaldays,
            (a.costoh*b.exchangeratenew) costoh_usd,
            (a.costprovision*b.exchangeratenew) costprovision_usd
        from fifoaging_latest_newsolution_pnp_nov a
        left join AzadeaWarehouse.dbo.dimexchangeratedwh b
            on upper(a.companyid)=upper(b.companyid)
),

factfifo_agg_2 as (
        select *,
            sum(qtyoh) over (partition by companyid, productkey, ltitemgroupid_it order by companyid, productkey, ltitemgroupid_it) qtyoh_agg, 
            sum(totaldays) over (partition by companyid, productkey, ltitemgroupid_it order by companyid, productkey, ltitemgroupid_it) totaldays_agg
        from factfifo_agg_1
),

factfifo_agg_3 as (
        select *, totaldays_agg/nullif(qtyoh_agg,0) ageindays_agg
        from factfifo_agg_2
)

select *,
    case 
        when [group] in ('1','2','5','6') and ageindays_agg <= 30 then '0-1M'
        when [group] in ('1','2','5','6') and ageindays_agg <= 60 then '1-2M'
        when [group] in ('1','2','5','6') and ageindays_agg <= 90 then '2-3M'
        when [group] in ('1','2','5','6') and ageindays_agg <= 180 then '3-6M'
        when [group] in ('1','2','5','6') and ageindays_agg <= 270 then '6-9M'
        when [group] in ('1','2','5','6') and ageindays_agg > 270 then '>9M'

        when [group] = '3' and ageindays_agg <= 540 then '0-18M'
        when [group] = '3' and ageindays_agg <= 720 then '18-24M'
        when [group] = '3' and ageindays_agg <= 810 then '24-27M'
        when [group] = '3' and ageindays_agg > 810 then '>27M'

        when [group] = '4' and ageindays_agg <= 270 then '0-9M'
        when [group] = '4' and ageindays_agg <= 360 then '9-12M'
        when [group] = '4' and ageindays_agg <= 540 then '12-18M'
        when [group] = '4' and ageindays_agg > 540 then '>18M'

    end stockbracket_agg,

    case 
        when [group] in ('1','2','5','6') and ageindays_agg <= 60 then 'Moving'
        when [group] in ('1','2','5','6') and ageindays_agg <= 90 then 'Slow Moving'
        when [group] in ('1','2','5','6') and ageindays_agg > 90 then 'Non Moving'

        when [group] = '3' and ageindays_agg <= 540 then 'Moving'
        when [group] = '3' and ageindays_agg <= 720 then 'Slow Moving'
        when [group] = '3' and ageindays_agg > 720 then 'Non Moving'

        when [group] = '4' and ageindays_agg <= 270 then 'Moving'
        when [group] = '4' and ageindays_agg <= 360 then 'Slow Moving'
        when [group] = '4' and ageindays_agg > 360 then 'Non Moving'

    end stockbracketdescription_agg

from factfifo_agg_3
where productid = '1035460' 
and companyid = 'QAT'

use AzadeaWarehouse



select *
from factscrdwh
where dataareaid = 'QAT'
and itemid = '1035460'
and finyear = '2026-27'
and month = 'Nov'
order by warehouse


select * from fact_inventory_with_provision_aging
where company = 'QAT'
and productid = '1035460'
order by warehouseid



select sum(total_stk_qty) total_stk_qty, sum(total_stk) total_stk, sum(total_stk_it) total_stk_it
from (
    select *,
        case 
            when 
            (sum(total_stk) over (partition by company, productkey order by company, productkey) /
                nullif(sum(total_stk_qty) over (partition by company, productkey order by company, productkey),0)) = 0
            then wac
            else 
                (sum(total_stk) over (partition by company, productkey order by company, productkey) /
                    nullif(sum(total_stk_qty) over (partition by company, productkey order by company, productkey),0))
        end wac2,
        case 
            when 
                sum(total_stk_qty) over (partition by company, productkey order by company, productkey) = 0
            then total_stk
            else 
                (sum(total_stk) over (partition by company, productkey order by company, productkey) /
                    nullif(sum(total_stk_qty) over (partition by company, productkey order by company, productkey),0)) * total_stk_qty
        end total_stk_it
    from fact_inventory_with_provision_aging
    where 1=1
    and ltitemgroupid_it in ('I','N')
    and department <> 'SERVICES'
    and company not in ('EGP','JOR','KWT')
) t


