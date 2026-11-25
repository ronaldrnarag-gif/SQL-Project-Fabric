

-- checks for sku's with multiple itemgroups 

; with base_agg as (
        select company, productid, ltitemgroupid_it,
            cast(sum(case when ltitemgroupid_it in ('I','N') then total_stk_qty else 0 end) as int) stk_qty_purch,
            cast(sum(case when ltitemgroupid_it not in ('I','N') then total_stk_qty else 0 end) as int) stk_qty_nonpurch,
            sum(total_stk_qty) total_stk_qty,
            ROW_NUMBER() over (partition by company,productid order by company, productid) as row_count
        from fact_inventory_historical
        where 1=1
            and finyear = '2026-27' 
            and [month] = 'NOV'
            and company not in ('JOR','EGP','KWT')
        group by company, productid, ltitemgroupid_it
        having sum(total_stk_qty) <> 0 
),

base_agg_1 as (
        select company, productid, max(row_count) maxrow
        from base_agg
        group by company, productid
),

base_agg_2 as (
    select a.*,b.maxrow, dp.vendorid vendorid_dp, dp.vendorname vendorname_dp, dp.vendorgroup vendorgroup_dp
    from base_agg a
    LEFT JOIN base_agg_1 b
        ON a.company=b.company
        AND a.productid=b.productid
    LEFT JOIN dimproduct dp
        ON UPPER(a.company)=UPPER(dp.companyid)
        AND a.productid=dp.productid
    where 1=1 
        and b.maxrow > 1
)

select * from base_agg_2

