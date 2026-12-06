-- Add inside the existing UnwrittenChronicles package. No Java client installation.
if not isClient() then return end
if UnwrittenChroniclesHutchTransportClient then return end
local runtime=require 'UnwrittenChroniclesHutchTransport/ClientRuntime'
local coordinator=require 'UnwrittenChroniclesHutchTransport/Coordinator'
local membership=require 'UnwrittenChroniclesHutchTransport/Membership'
local hydration=require 'UnwrittenChroniclesHutchTransport/Hydration'
local corpses=require 'UnwrittenChroniclesHutchTransport/Corpses'
local bootstrap=require 'UnwrittenChroniclesHutchTransport/Bootstrap'
local cache=require 'UnwrittenChroniclesHutchTransport/NestCache'
require 'UnwrittenChroniclesHutchCorpseGuard'
UnwrittenChroniclesHutchTransportClient=runtime({coordinator=function()
    local b=bootstrap()
    return coordinator(membership,hydration,{makeCorpses=corpses,makeCache=cache,bootstrapAtHutch=function(h,item,pid,oid) return b.create(h,item,pid,oid) end})
end})
UnwrittenChroniclesHutchTransportClient.install()
