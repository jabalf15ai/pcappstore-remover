/*
    PC App Store Remover - YARA rule
    Detects the "PC App Store" components published by FAST CORPORATION LTD.

    Author  : Anas Alluhaibi (JABALF15) - Al-Madinah Al-Munawwarah, Saudi Arabia
    Version : 1.0.0 (2026-12-18)
    License : MIT
    Project : https://github.com/jabalf15ai/pcappstore-remover

    Every string below was found in the real build fa.2050g files
    (static analysis only - nothing was executed).
    Tested: 5/5 samples, 0 hits on 517 clean PE files, and still 5/5
    when the certificate serial is changed (re-signed build).
*/

rule PCAppStore_FastCorporation_Adware
{
    meta:
        description  = "PC App Store (FAST CORPORATION LTD) adware / potentially unwanted program"
        author       = "Anas Alluhaibi (JABALF15)"
        date         = "2026-12-18"
        version      = "1.0.0"
        reference    = "https://github.com/jabalf15ai/pcappstore-remover"
        sample_build = "fa.2050g"
        cert_serial  = "0EB3C78F7B29D03CD31F438240EAFF3B"

    strings:
        // Serial number of the code-signing certificate (inside every signed file)
        $cert = { 0E B3 C7 8F 7B 29 D0 3C D3 1F 43 82 40 EA FF 3B }

        // Publisher name and build-path marker (present in all 5 components)
        $pub = "Fast Corporation LTD" ascii wide nocase
        $pdb = "\\fa_rss\\" ascii wide

        // Component markers
        $s1 = "PcAppStoreSRV" ascii wide
        $s2 = "Global\\PcAppSharedMemory" ascii wide
        $s3 = "Local\\PCAppStoreWatchdog" ascii wide
        $s4 = "d74queuslupub.cloudfront.net/p.gif?guid=" ascii wide
        $s5 = "uploader.php?src=crash_data" ascii wide
        $s6 = "isPCAppRunning" ascii wide
        $s7 = "startupFolderLnkExists" ascii wide
        $s8 = "\\PC App Store.lnk" ascii wide

    condition:
        uint16(0) == 0x5A4D and
        (
            $cert or                      // signed with this certificate
            ( $pub and $pdb ) or          // same publisher + same build tree (new certificate)
            ( $pdb and 2 of ($s*) ) or    // unsigned build of the same tree
            3 of ($s*)                    // component markers alone
        )
}
