CREATE OR ALTER Proc [dbo].[Sp_get_attchment_list] (@Woid as bigint, @Con_Id as bigint = 0)    
as      
begin     
 if(@Con_Id <> 0)    
  begin    
   
   Select replace(Original_Path,convert(varchar(1000),@Woid)+'_','') as ATTACHMENTNAME,isnull(Attachment_Path,'') as ATTACHMENTPATH, '' ATTACHMENTSIZE    
   from WO_Conversation_Attachment c    
   where isnull(Attachment_Path,'')<>'' and c.Conversation_Id = @Con_Id     

  end    
 else    
  begin  
  
   Select EA.ATTACHMENTNAME,EA.ATTACHMENTPATH,Convert(varchar(1000),(isnull(EA.ATTACHMENTSIZE,0)/1024)) + ' KB' AS ATTACHMENTSIZE     
   from WorkOrder W inner join EWS_received_emails E on (W.Email_requestid=SLNO)    
   Inner join SDeskAttachment EA on (EA.Email_id=E.SLNO)    
   where isnull(isInline,0)=0 and W.WORKORDERID=@Woid     
   
   Union all     
   Select replace(Original_Name,convert(varchar(1000),@Woid)+'_',''),'~/req_attachments/' + isnull(Attachment_Path,'') ,'' ATTACHMENTSIZE     
   from WO_Attachments     
   where isnull(Attachment_Path,'')<>'' and WOID=@Woid

   Union all
   Select replace(Original_Name,convert(varchar(1000),@Woid)+'_',''), isnull(Attachment_Path,''), '' ATTACHMENTSIZE
   from Legacy_WO_Attachments
   where isnull(Attachment_Path,'')<>'' and WOID=@Woid    
  
  end    
     
    
End