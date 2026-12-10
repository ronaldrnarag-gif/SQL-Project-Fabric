

/*
changes in factinventory_with_provision_aging, 20261209
-- fix on these scenarios : 
1- 0 Qty with Value
2- mismatch in number sign between Qtyoh and Value oh
3- correction on provision value due to above 2 scenarios
*/

with stockfile_agg_1 as (
-- WAC
-- if total stock qty = 0 then wac = wac 
-- else, total stock/total stk qty 
    select *,
        case 
            when 
                sum(total_stk_qty) over (partition by company, productkey order by company, productkey) = 0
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
    -- and company = 'UAE'
    and company not in ('EGP','JOR','KWT')
),

stockfile_agg_2 as (
    select *,
        CASE 
            WHEN dept2 = 'LIFESTYLE'
                and department <> 'BOOKS'
                and brand <> 'STANL'
                and storetype not in ('Demo','Defective')
                THEN 'Cat1'
            WHEN dept2 = 'LIFESTYLE'
                and department <> 'BOOKS'
                and brand = 'STANL'
                and storetype not in ('Demo','Defective')
                THEN 'Cat2'
            WHEN department = 'MUSIC'
                and subdepartment in ('CDS','VINYL','DVD/BLU-RAY','CASSETTES')
                and storetype not in ('Demo','Defective')
                THEN 'Cat3'
            WHEN department IN ('MUSIC','BOOKS')
                and subdepartment NOT IN ('CDS','VINYL','DVD/BLU-RAY','CASSETTES')
                and storetype not in ('Demo','Defective')
                THEN 'Cat4'
            WHEN dept2 = 'TECH'
                and department <> 'MUSIC'
                and ishardware = 'Yes'
                and storetype not in ('Demo','Defective')
                THEN 'Cat5'
            WHEN dept2 = 'TECH'
                and department <> 'MUSIC'
                and ishardware = 'No'
                and storetype not in ('Demo','Defective')
                THEN 'Cat6'
            WHEN storetype IN ('Demo','Defective')
                THEN 'Cat7'
        END prov_grouping
    from stockfile_agg_1
),

stockfile_agg_3 as (
select *,
    case 
        when prov_grouping = 'Cat1' and stockbracket = '3-6M' 
            then 0.1 * total_stk_it
        when prov_grouping = 'Cat1' and stockbracket = '6-9M' 
            then 0.3 * total_stk_it
        when prov_grouping = 'Cat1' and stockbracket = '>9M' 
            then 0.5 * total_stk_it

        when prov_grouping = 'Cat2' and stockbracket = '3-6M' 
            then 0.1 * total_stk_it
        when prov_grouping = 'Cat2' and stockbracket = '6-9M' 
            then 0.3 * total_stk_it
        when prov_grouping = 'Cat2' and stockbracket = '>9M' 
            then 0.5 * total_stk_it

        when prov_grouping = 'Cat3' and stockbracket = '18-24M' 
            then 0.1 * total_stk_it
        when prov_grouping = 'Cat3' and stockbracket = '24-27M' 
            then 0.5 * total_stk_it
        when prov_grouping = 'Cat3' and stockbracket = '>27M' 
            then 0.5 * total_stk_it

        when prov_grouping = 'Cat4' and stockbracket = '9-12M' 
            then 0.1 * total_stk_it
        when prov_grouping = 'Cat4' and stockbracket = '12-18M' 
            then 0.5 * total_stk_it
        when prov_grouping = 'Cat4' and stockbracket = '>18M' 
            then 0.5 * total_stk_it

        when prov_grouping = 'Cat5' and stockbracket = '6-9M' 
            then 0.25 * total_stk_it
        when prov_grouping = 'Cat5' and stockbracket = '>9M' 
            then 0.5 * total_stk_it

        when prov_grouping = 'Cat6' and stockbracket = '3-6M' 
            then 0.1 * total_stk_it
        when prov_grouping = 'Cat6' and stockbracket = '6-9M' 
            then 0.25 * total_stk_it
        when prov_grouping = 'Cat6' and stockbracket = '>9M' 
            then 0.5 * total_stk_it

        when prov_grouping = 'Cat7' and stockbracket = '2-3M' 
            then 0.1 * total_stk_it
        when prov_grouping = 'Cat7' and stockbracket = '3-6M' 
            then 0.1 * total_stk_it
        when prov_grouping = 'Cat7' and stockbracket = '6-9M' 
            then 0.25 * total_stk_it
        when prov_grouping = 'Cat7' and stockbracket = '>9M' 
            then 0.5 * total_stk_it
        else 0
    end total_prov_it
from stockfile_agg_2
)

select company, prov_grouping, stockbracketdescription, stockbracket, 
    sum(total_stk_qty) total_stk_qty, sum(total_stk) total_stk, sum(total_stk_it) total_stk_it,
    sum(total_prov) total_prov, sum(total_prov_it) total_prov_it
from stockfile_agg_3
group by company, prov_grouping, stockbracketdescription, stockbracket


