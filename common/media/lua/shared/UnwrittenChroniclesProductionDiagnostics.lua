-- Production cleanup policy: owner/admin sandbox opt-in; default off.
-- This controls diagnostics/UI visibility only, never authorization or evidence.
UnwrittenChroniclesProductionDiagnostics = UnwrittenChroniclesProductionDiagnostics or {}

function UnwrittenChroniclesProductionDiagnostics.isEnabled()
    return SandboxVars ~= nil and SandboxVars.UnwrittenChroniclesZ ~= nil
        and SandboxVars.UnwrittenChroniclesZ.ProductionDiagnostics == true
end
