
--declare @EOD as date = '2025-03-31'
--declare @EOD as date = '2025-01-31'


DECLARE @Book TABLE (		[BookCode] VARCHAR(20)			)

DECLARE @Treatment TABLE	(		[Treatment] VARCHAR(20)		)

DECLARE @EOD TABLE	(		[EODdate] date			)

DECLARE @Status TABLE	(		[Status] varchar(50)			)

SET NOCOUNT ON

	insert into @Book (bookcode)
	select bookcode from dbo.BookDetail
	where bookcode not in ('PGMS.APML', 'PGMS.RPM', 'BM.AAS', 'BM.AAQ', 'NETTING-PGMS', 'ND.NID')

--    insert @Book values ('BM.AAML.CU')


	--insert @Treatment values ('Accruals')
	insert @Treatment values ('Inventory valuation')
--	insert @Treatment values ('Leasing and Borrowing')

	insert @Treatment values ('Realized MTM PnL')
	insert @Treatment values ('Unrealized MTM PnL')

	insert into @EOD (eoddate )
	select distinct periodenddate from dbo.accountingperiod
	where PeriodEndDate > '2025-03-31'

	--2.	MTM: October to August
	--3.	Inventory Valuation: Available from November onwards (changed to apr onwards - verified by Gill that only onwards of June ME there is data)


	--insert @EOD values ('2025-08-31')

	--insert into @Status (Status)
	--select distinct [Name] from dbo.PostingStatus

	insert @status values ('PostedOk')
	insert @status values ('Reversed')


SET NOCOUNT OFF

select * from @Book
select * from @EOD
select * from @Status

declare @ShowDetails as bit = 1
declare @showLatest as bit = 0
declare @showTest as bit = 0

		; with latestprocess as 
		  (SELECT peg.bookcode, peg.businessdate, ppt.id as processTypeID, max(pp.id) as latestProcess
		  FROM dbo.postingextractgroup as peg 
		  join dbo.postingextractgrouptype pegt  on peg.[PostingExtractGroupTypeID] = pegt.ID
		  join dbo.postingExtract as pe  on pe.[PostingExtractGroupID] = peg.ID
		  join dbo.postingextracttype as pet  on  pe.postingextracttypeID = pet.ID
		  join dbo.[PostingProcess] pp  on pp.PostingExtractID =  pe.ID
		  join dbo.[PostingProcessType] ppt  on pp.PostingProcessTypeID = ppt.ID
		  join @Book b on peg.BookCode = b.BookCode
		  join @EOD eod on peg.BusinessDate = eod.EODdate
		  join @Treatment t on ppt.Name = t.Treatment
		  where  pegt.Name = 'MonthEnd' 
		  group by peg.Bookcode, peg.BusinessDate, ppt.id )

		SELECT  @@servername as [Env], 'SAP Posting' as [Type]
		    , peg.BookCode
			, peg.BusinessDate
			, peg.[ID] as [ExtractGroup-ID]
			, peg.PostingExtractGroupModeID as TestMode
			, pe.ID as [Extract-ID]
			  , ppt.Name as [ProcessType]
			  , pp.ID as [PostingProcess-ID]
			  , ( case when pp.id = lp.latestProcess then 'Latest' else 'Superceded' end ) as isLatestProcess
		  , pp.StartDateTime
			  , pp.EndDateTime
			  , pp.WasProcessSuccessful
--			  , pha.InternalCompanyCode
			  , concat(ps.name , case when isnull(cast(pdoc.ReversedPostingDocumentID as varchar(100)),'') <> '' then ' - Reversal' else '' end  )   as [DocumentStatus]
			  , sum(isnull(pda.amount,0)) as [Total]
			  , count(distinct pdoc.ID) as [NoTransactions]
		  FROM dbo.postingextractgroup as peg 
		  join @Book b on peg.BookCode = b.BookCode
		  join @EOD eod on peg.BusinessDate = eod.eoddate
		  join dbo.postingextractgrouptype pegt  on peg.[PostingExtractGroupTypeID] = pegt.ID
		  join dbo.postingExtract as pe  on pe.[PostingExtractGroupID] = peg.ID
		  join dbo.postingextracttype as pet  on  pe.postingextracttypeID = pet.ID
		  join dbo.[PostingProcess] pp  on pp.PostingExtractID =  pe.ID
		  join dbo.[PostingProcessType] ppt  on pp.PostingProcessTypeID = ppt.ID
		  join @Treatment t on ppt.Name = t.Treatment
		  left join latestprocess lp on lp.BookCode = peg.BookCode and lp.BusinessDate = peg.BusinessDate and lp.processTypeID = ppt.id and lp.latestProcess = pp.id
		  left join dbo.[PostingDocument] as pdoc  on pdoc.PostingProcessID = pp.ID
		  left join dbo.PostingHeaderAggregation as pha   on pha.ID = pdoc.[PostingHeaderAggregationID]   
		  left join dbo.[PostingDetailaggregation] as pda  on pda.PostingHeaderaggregationID = pha.ID
		  left join dbo.PostingStatus as ps  on pdoc.PostingStatusID = ps.ID
		  where  pegt.Name = 'MonthEnd'
		  and (pda.isbalancesheet = 1 or isnull(pda.isbalancesheet,'') = '')
		  group by 	peg.BookCode, peg.BusinessDate, peg.[ID] 
			  , pp.ID 
			  , ppt.Name
			  , peg.PostingExtractGroupModeID
			  , concat(ps.name , case when isnull(cast(pdoc.ReversedPostingDocumentID as varchar(100)),'') <> '' then ' - Reversal' else '' end  )
--	  			  , pha.InternalCompanyCode
				  , pp.StartDateTime
			  , pp.EndDateTime
			  , pp.WasProcessSuccessful
			  , pe.id
			  , ( case when pp.id = lp.latestProcess then 'Latest' else 'Superceded' end)
			order by peg.BookCode, peg.BusinessDate, peg.[ID] desc, ppt.Name 
			  , pp.ID desc
--			  , pha.internalcompanycode
			  , concat(ps.name , case when isnull(cast(pdoc.ReversedPostingDocumentID as varchar(100)),'') <> '' then ' - Reversal' else '' end  ) 
	
	
		if ( @ShowDetails = 1 )
		begin

		; with latestprocess as 
		  (SELECT peg.bookcode, peg.businessdate, ppt.id as processTypeID, max(pp.id) as latestProcess
		  FROM dbo.postingextractgroup as peg 
		  join dbo.postingextractgrouptype pegt  on peg.[PostingExtractGroupTypeID] = pegt.ID
		  join dbo.postingExtract as pe  on pe.[PostingExtractGroupID] = peg.ID
		  join dbo.postingextracttype as pet  on  pe.postingextracttypeID = pet.ID
		  join dbo.[PostingProcess] pp  on pp.PostingExtractID =  pe.ID
		  join dbo.[PostingProcessType] ppt  on pp.PostingProcessTypeID = ppt.ID
		  join @Book b on peg.BookCode = b.BookCode
		  join @EOD eod on peg.BusinessDate = eod.EODdate
		  join @Treatment t on ppt.Name = t.Treatment
		  where  pegt.Name = 'MonthEnd' 
		  group by peg.Bookcode, peg.BusinessDate, ppt.id )
		 SELECT @@servername as [Env]
				,  (case when @@servername = 'sqlmarketingprod' then 1 else -1 end ) * pda.amount as [AdjustedAmount] 
				, case when pda.amount = 0 then 'Y' else 'N' end as isZero
				, 'SAP Posting' as [Type]
				, peg.bookcode
				, peg.businessdate
				, peg.[ID] as [Extract Group ID]
				, peg.PostingExtractGroupModeID as TestMode
				  , ppt.Name as PostingType
				  , pp.ID as [PostingID]
				  , case when pp.id = lp.latestProcess then 'Latest' else 'Superceded' end as isLatest
				  , pdoc.ID as [DocumentID]
				  , ps.name  +  case when pdoc.ReversedPostingDocumentID is not null then ' - Reversal' else '' end     as [DocumentStatus]
				  , pdoc.SapDocumentReference
				  , case when pdoc.RelatedPostingDocumentID is not null then 'Related : ' + cast(pdoc.RelatedPostingDocumentID as varchar(100)) + '  ' else '' end 
				  + case when pdoc.ReversalPostingDocumentID is not null then 'Reversed by : ' + cast(pdoc.ReversalPostingDocumentID as varchar(100)) + '  ' else '' end 
				  + case when pdoc.ReversedPostingDocumentID is not null then 'Reversal of : ' + cast(pdoc.ReversedPostingDocumentID as varchar(100)) + '  ' else '' end as [RelatedDoc]
				  , peg.name as [Extract Group Name]
				  , pegt.Name as [Extract Group Type]
				  , peg.bookcode as [Book]
				  , pe.ID as [ExtractID]
				  , pet.name as [Extract Type]
				  , pe.[WasExtractSuccessful]
				  ,peg.[BusinessDate]
				  ,pe.[StartDateTime]
				  ,pe.[EndDateTime]
				  , pha.Reference,  pda.PaymentBlockKey
				  , pha.*, pda.*
			  FROM dbo.postingextractgroup as peg   
			  join @Book b on b.BookCode = peg.BookCode
		      join @EOD eod on peg.BusinessDate = eod.EODdate
			  join dbo.postingextractgrouptype pegt   on peg.[PostingExtractGroupTypeID] = pegt.ID
			  join dbo.postingExtract as pe   on pe.[PostingExtractGroupID] = peg.ID
			  join dbo.postingextracttype as pet   on  pe.postingextracttypeID = pet.ID
			  join dbo.[PostingProcess] pp   on pp.PostingExtractID =  pe.ID
			  join dbo.[PostingProcessType] ppt   on pp.PostingProcessTypeID = ppt.ID
			  join @Treatment t on ppt.Name = t.Treatment
		      left join latestprocess lp on lp.BookCode = peg.BookCode and lp.BusinessDate = peg.BusinessDate and lp.processTypeID = ppt.id and lp.latestProcess = pp.id
			  join dbo.[PostingDocument] as pdoc   on pdoc.PostingProcessID = pp.ID
			  join dbo.PostingHeaderAggregation as pha    on pha.ID = pdoc.[PostingHeaderAggregationID]   
			  join dbo.[PostingDetailaggregation] as pda   on pda.PostingHeaderaggregationID = pha.ID
			  join dbo.PostingStatus as ps   on pdoc.PostingStatusID = ps.ID
			  join  @Status s on ps.name = s.Status
			  
			  where pegt.Name = 'MonthEnd'

			  and pp.id = ( case when @showLatest = 1 then lp.latestProcess else pp.id end)
			  and peg.PostingExtractGroupModeID = ( case when @showTest = 1 then peg.PostingExtractGroupModeID else 1 end )
				order by peg.BookCode,peg.businessdate,  peg.[ID],ppt.name, pp.ID, pdoc.id, pda.lineitemnumber
		end  -- show details
 
