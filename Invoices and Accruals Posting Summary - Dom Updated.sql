declare @withMessages as bit = 0

; with latestExtract as 
( select peg.name as ExtractName
, substring(peg.name, charindex(' - ',peg.name) + 3, charindex(' extract',peg.name) - charindex(' - ',peg.name) - 2) as MasterInvoice
, max(pe.ID) as LatestExtractID
  FROM  dbo.[PostingExtract] pe 
  join dbo.[PostingExtractGroup] peg on pe.[PostingExtractGroupID] = peg.ID
  join dbo.[PostingExtractGroupType] pegt on peg.[PostingExtractGroupTypeID] = pegt.ID
  join dbo.postingextracttype as pet on  pe.postingextracttypeID = pet.ID
  where  pegt.Name in ('MonthEnd', 'Invoice')
  and   pet.Name in ('CashFlowExtract') --'AccrualsExtract', 
group by peg.name
)
, latestProcess as 
(
		 select pe.ID as ExtractID
		 , max(pp.ID) as LatestProcessID
		 FROM dbo.postingextractgroup as peg 
			  join dbo.postingextractgrouptype pegt on peg.[PostingExtractGroupTypeID] = pegt.ID
			  join dbo.postingExtract as pe on pe.[PostingExtractGroupID] = peg.ID
			  join dbo.postingextracttype as pet on  pe.postingextracttypeID = pet.ID
			  join dbo.[PostingProcess] pp on pp.PostingExtractID =  pe.ID
			  join dbo.[PostingProcessType] ppt on pp.PostingProcessTypeID = ppt.ID
  where  pegt.Name in ('MonthEnd', 'Invoice')
  and   pet.Name in ('CashFlowExtract') --'AccrualsExtract', 
--		and peg.name = 'Invoice - 205271 extract'
		group by pe.ID
)


		SELECT  peg.bookcode
		, pdoc.id as DocumentID
		, peg.InvoiceID
		, pegt.id as PostingExtractGroupTypeID
		, case when pdoc.ReversedPostingDocumentID is not null then 1 else 0 end as IsReversal
		, pegt.Name as PostingExtractGroupType
		, pet.name as ExtractType
		, peg.name as ProcessName
		, peg.BusinessDate
		, peg.ID as ExtractGroupID
		, peg.TestMode
		, peg.[PostingExtractGroupModeID]
		, pe.ID as ExtractID
		, case when isnull(le.LatestExtractID,0) <> pe.ID then 'Superceded' else 'LatestExtract' end as [IsLatestExtract]
		, pp.ID as ProcessID
		, case when isnull(lp.LatestProcessID,0) <> pp.ID then 'Superceded' else 'LatestProcess' end as [IsLatestProcess]
		, lp.latestprocessID
		, le.MasterInvoice as Invoice
		, pdoc.postingprocessID,  ps.name  + case when pdoc.ReversedPostingDocumentID is not null then ' - Reversal' else '' end as [Status]
		,  pha.InternalCompanyCode + ' ' +  pdoc.SapDocumentReference as SAPDoc
		,pdoc.SapDocumentReference 
		, pha.Reference--, ph.IsAggregate--, pd.PaymentBlockKey
	--	, ph.id as headerID
		, pha.*
		  FROM dbo.postingextractgroup as peg 
			  join dbo.postingextractgrouptype pegt on peg.[PostingExtractGroupTypeID] = pegt.ID
			  join dbo.postingExtract as pe on pe.[PostingExtractGroupID] = peg.ID
			  join dbo.postingextracttype as pet on  pe.postingextracttypeID = pet.ID
			  left join latestExtract le on le.extractname = peg.name
			  join dbo.[PostingProcess] pp on pp.PostingExtractID =  pe.ID
			  left join latestProcess lp on lp.LatestProcessID = pp.ID
			  join dbo.[PostingProcessType] ppt on pp.PostingProcessTypeID = ppt.ID
			  join dbo.[PostingDocument] as pdoc on pdoc.PostingProcessID = pp.ID
		  left join dbo.PostingHeaderAggregation as pha  on pha.ID = pdoc.[PostingHeaderAggregationID]  
--		  left join dbo.[PostingDetailaggregation] as pda on pda.PostingHeaderaggregationID = pha.ID
		  left join dbo.PostingStatus as ps on pdoc.PostingStatusID = ps.ID
  where  pegt.Name in ('Invoice') -- 'MonthEnd', 
  and   pet.Name in ('CashFlowExtract') --'AccrualsExtract', 
		and bookcode not in ('PGMS.APML', 'PGMS.RPM', 'BM.AAS', 'BM.AAQ', 'NETTING-PGMS')
		and pha.InternalCompanyCode not in ('X853', 'X894')
and pha.FiscalYear = 2025
and pha.Period > 3
and peg.PostingExtractGroupModeID = 1
and ps.Name in ('PostedOk', 'Paid', 'InPaymentRun')
		and lp.LatestProcessID =  pp.ID
		and le.LatestExtractID = pe.ID 
order by processid desc
