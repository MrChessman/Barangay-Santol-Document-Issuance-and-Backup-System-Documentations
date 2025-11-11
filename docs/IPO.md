# IPO Diagram – Barangay Santol Document Issuance System

This IPO diagram captures the transaction-centric flow: the secretary enters per-issuance details, the system generates an official document, stores minimal metadata and the PDF artifact, then performs automated local backup and opportunistic cloud sync to Google Drive.

> Privacy note: The system does not maintain a master resident registry. Personal data is tied only to a specific issuance record, in line with the Data Privacy Act.

```mermaid
%% Rendered from docs/diagrams/ipo-diagram.mmd
flowchart LR

  subgraph Input
    I1["Secretary credentials"]
    I2["Document type (Certificate, Clearance, Indigency)"]
    I3["Purpose of request"]
    I4["Requester details (per issuance only)"]
    I5["Officer-in-charge"]
    I6["Correction/amendment reason (when applicable)"]
    I7["Consent/acknowledgment"]
  end

  subgraph Process
    P1["Authenticate user"]
    P2["Capture & validate issuance data"]
    P3["Select template & generate PDF"]
    P4["Assign issuance ID & store metadata (IssuanceRecord)"]
    P5["Save PDF artifact & compute hash"]
    P6["Auto local backup (write to backup folder)"]
    P7["Queue cloud sync; retry when online (Google Drive, TLS)"]
    P8["Write audit log; notify status/errors"]
  end

  subgraph Output
    O1["Printed/saved official document (PDF)"]
    O2["Stored issuance record + artifact reference & hash"]
    O3["Backup status notifications (local/cloud)"]
    O4["Cloud sync status or 'queued for sync'"]
    O5["Audit log entries"]
    O6["Reports & statistics"]
  end

  I1 --> P1
  I2 --> P2
  I3 --> P2
  I4 --> P2
  I5 --> P2
  I6 --> P2
  I7 --> P2
  P1 --> P2
  P2 --> P3
  P3 --> P4
  P4 --> P5
  P5 --> P6
  P6 --> P7
  P7 --> P8

  P3 --> O1
  P4 --> O2
  P6 --> O3
  P7 --> O4
  P8 --> O5
  P4 --> O6
```

How to use
- You can embed this section directly into your main README.
- If you need a static image (PNG/SVG), export using a Mermaid renderer or VS Code Mermaid extension.
