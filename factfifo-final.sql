

; WITH factfifo_agg_1 as (
        select 
            a.*,
            (a.qtyoh * a.ageindays) totaldays,
            (a.costoh*b.exchangeratenew) costoh_usd,
            (a.costprovision*b.exchangeratenew) costprovision_usd
        from factfifoaging_historical a
        left join dimexchangeratedwh b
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