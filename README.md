# Mini-Enterprise Active Directory Lab (`corp.local`)

A mini lab with Windows Server 2025, Active Directory Domain Services, and Windows 10 Pro as a client within VMware. This lab simulates a multi-department corporate environment and documents my learning process. I used a PowerShell automation script to create users, groups, and OUs and move appropriate objects to their places, applied AGDLP group nesting, hardened GPOs, deployed Windows LAPS, and at the end enabled security auditing. 


---


## 1. Lab Topology & Infrastructure

The environment runs on an isolated VMware LAN segment (`CorpNet` - `10.10.10.0/24`) with static IP addressing and internal DNS resolution handled by `DC01`.


| Hostname | OS | Role | IP Address |
| :--- | :--- | :--- | :--- |
| **DC01** | Windows Server 2022 | Domain Controller, DNS, GPO, LAPS | `10.10.10.10` |
| **SRV01** | Windows Server 2022 | Member Server (File / App Services) | `10.10.10.20` |
| **CLIENT01** | Windows 10/11 | Corporate Workstation | `10.10.10.30` |


![Domain Structure](screenshots/structure.png)


---


## 2. Phase 1 & 2: Domain Setup & PowerShell Automation

Instead of manually creating objects via GUI, the organizational hierarchy, department groups, and test accounts were deployed using [`Deploy-ADStructure.ps1`](scripts/Deploy-ADStructure.ps1).

* **OU Hierarchy:** Separated objects into `_CorpUsers`, `_CorpComputers`, `_CorpGroups`, and `_ServiceAccounts` with sub-OUs for `IT`, `HR`, `Finance`, and `Sales`.

* **AGDLP Implementation:** Users are placed into Global Groups (`GG_*`), which are nested into Domain Local Groups (`DL_*`) to manage resource access cleanly.



![PowerShell Automation and OU Structure](screenshots/02-phase02-ou-users.png)


---


## 3. Phase 3: Security Hardening, Delegation & Windows LAPS

* **Group Policy Objects (GPO):**
  * `GPO_Corp_SecurityBaseline`: Enforced password-protected screen lock after 10 minutes of inactivity across `_CorpUsers`.
  * `GPO_Sales_BlockUSB`: Restricted removable storage access for the `Sales` department.

* **Delegation of Control:** Delegated password-reset permissions on `Sales` and `HR` OUs to `GG_IT_HelpDesk` without granting Domain Admin rights.

* **Fine-Grained Password Policy (FGPP):** Created `PSO_IT_StrictPassword` (Precedence `10`) requiring a 14-character minimum password length for `GG_IT_Staff`.

* **Windows LAPS:** Configured Active Directory-backed local administrator password rotation across `_CorpComputers`.


![Windows LAPS Verification](screenshots/03-phase03-laps.png)


---


## 4. Phase 4: Security Auditing & Event Monitoring

Enabled **Advanced Audit Policy Configuration** to track authentication, privilege use, and directory changes in Event Viewer:

* `4624` / `4625` — Successful & failed account logons

* `4672` — Special privileges assigned to new logon

* `4771` — Kerberos pre-authentication events

* `4728` — Member added to a security-enabled global group

![Security Audit Logs](screenshots/04-phase04-audit-logs.png)


---


## 5. Key Takeaways & Troubleshooting Notes

* **LAPS Pull Architecture:** Firstly, I thought DC01 was the actor that changes the password with LAPS; thus, I didn't update the group policies on the member server and client. And I faced a problem with the password not resetting. Then, I updated with `gpupdate /force` and the problem was solved.

* **Computer vs. User GPO Scope:** [Buraya öz sözlərinlə yaz: `gpresult /r` çıxışında siyasətlərin hansı bölmədə göründüyünü və yoxlama qaydasını]

* **Administrative Tiering:** [Buraya öz sözlərinlə yaz: Domain Admin ilə lokal admin girişlərinin fərqi və LAPS-ın niyə vacib olduğu]