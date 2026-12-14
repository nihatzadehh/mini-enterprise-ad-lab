Import-Module ActiveDirectory

$DomainDN = "DC=corp,DC=local"
$DefaultPass = ConvertTo-SecureString "P@ssw0rd2026!" -AsPlainText -Force
$Departments = @("IT", "HR", "Finance", "Sales")

$RootOUs = @("_CorpUsers", "_CorpComputers", "_CorpGroups", "_ServiceAccounts")
foreach ($ou in $RootOUs) {
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$ou'" -SearchBase $DomainDN -ErrorAction SilentlyContinue)) {
        New-ADOrganizationalUnit -Name $ou -Path $DomainDN -ProtectedFromAccidentalDeletion $true
    }
}

foreach ($dept in $Departments) {
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$dept'" -SearchBase "OU=_CorpUsers,$DomainDN" -ErrorAction SilentlyContinue)) {
        New-ADOrganizationalUnit -Name $dept -Path "OU=_CorpUsers,$DomainDN"
    }

    $GGName = "GG_${dept}_Staff"
    if (-not (Get-ADGroup -Filter "Name -eq '$GGName'" -ErrorAction SilentlyContinue)) {
        New-ADGroup -Name $GGName -GroupScope Global -GroupCategory Security -Path "OU=_CorpGroups,$DomainDN"
    }

    $DLName = "DL_${dept}_Share_RW"
    if (-not (Get-ADGroup -Filter "Name -eq '$DLName'" -ErrorAction SilentlyContinue)) {
        New-ADGroup -Name $DLName -GroupScope DomainLocal -GroupCategory Security -Path "OU=_CorpGroups,$DomainDN"
    }

    Add-ADGroupMember -Identity $DLName -Members $GGName -ErrorAction SilentlyContinue
}

if (-not (Get-ADGroup -Filter "Name -eq 'GG_IT_HelpDesk'" -ErrorAction SilentlyContinue)) {
    New-ADGroup -Name "GG_IT_HelpDesk" -GroupScope Global -GroupCategory Security -Path "OU=_CorpGroups,$DomainDN"
}

$Users = @(
    @{ Name="Elvin Mammadov"; Sam="e.mammadov"; Dept="IT"; HelpDesk=$true },
    @{ Name="Aysel Aliyeva"; Sam="a.aliyeva"; Dept="IT"; HelpDesk=$false },
    @{ Name="Nigar Hasanova"; Sam="n.hasanova"; Dept="HR"; HelpDesk=$false },
    @{ Name="Kamran Quliyev"; Sam="k.quliyev"; Dept="Finance"; HelpDesk=$false },
    @{ Name="Tural Rahimov"; Sam="t.rahimov"; Dept="Sales"; HelpDesk=$false }
)

foreach ($u in $Users) {
    $TargetOU = "OU=$($u.Dept),OU=_CorpUsers,$DomainDN"
    if (-not (Get-ADUser -Filter "SamAccountName -eq '$($u.Sam)'" -ErrorAction SilentlyContinue)) {
        New-ADUser -Name $u.Name `
                   -SamAccountName $u.Sam `
                   -UserPrincipalName "$($u.Sam)@corp.local" `
                   -Path $TargetOU `
                   -AccountPassword $DefaultPass `
                   -Enabled $true `
                   -ChangePasswordAtLogon $false
    }
    Add-ADGroupMember -Identity "GG_$($u.Dept)_Staff" -Members $u.Sam -ErrorAction SilentlyContinue
    if ($u.HelpDesk) {
        Add-ADGroupMember -Identity "GG_IT_HelpDesk" -Members $u.Sam -ErrorAction SilentlyContinue
    }
}

Get-ADComputer "SRV01" -ErrorAction SilentlyContinue | Move-ADObject -TargetPath "OU=_CorpComputers,$DomainDN"
Get-ADComputer "CLIENT01" -ErrorAction SilentlyContinue | Move-ADObject -TargetPath "OU=_CorpComputers,$DomainDN"

Write-Host "AD structure is deployed" -ForegroundColor Green
