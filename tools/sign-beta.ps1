param([Parameter(Mandatory=$true)][ValidateSet('Prepare','Sign')][string]$Mode)
$ErrorActionPreference='Stop'
$root=(Get-Location).Path
$utf8=[Text.UTF8Encoding]::new($false)
$raw=[Convert]::FromBase64String($env:NOCTURNE_SIGNING_KEY)
$rsa=[Security.Cryptography.RSA]::Create()
try {
    [xml]$doc=$utf8.GetString($raw)
    if($doc.DocumentElement.Name -ne 'RSAKeyValue'){throw 'Invalid signing key format.'}
    $parameters=[Security.Cryptography.RSAParameters]::new()
    foreach($name in @('Modulus','Exponent','P','Q','DP','DQ','InverseQ','D')){
        $node=$doc.DocumentElement.SelectSingleNode($name)
        if($null -eq $node){throw 'Incomplete signing key.'}
        $parameters.$name=[Convert]::FromBase64String($node.InnerText)
    }
    $rsa.ImportParameters($parameters)
    if($rsa.KeySize -lt 3072){throw 'Signing key too short.'}
    $pub=$rsa.ExportParameters($false)
    $xml='<RSAKeyValue><Modulus>'+[Convert]::ToBase64String($pub.Modulus)+'</Modulus><Exponent>'+[Convert]::ToBase64String($pub.Exponent)+'</Exponent></RSAKeyValue>'
    $pubPath=Join-Path $root 'feeds/official-public-key.xml'
    $sourcePath=Join-Path $root 'feeds/source-v2.json'
    if(Test-Path -LiteralPath $pubPath){
        if([IO.File]::ReadAllText($pubPath).Trim() -cne $xml){throw 'Existing official key differs. Never rotate silently.'}
    }
    if($Mode -eq 'Prepare'){
        [IO.File]::WriteAllText($pubPath,$xml,$utf8)
        $source=[ordered]@{url='https://raw.githubusercontent.com/LusnaProd/Nocturne-Releases/main/feeds/beta-v2.json';channel='beta';publicKey=$xml}
        [IO.File]::WriteAllText($sourcePath,($source|ConvertTo-Json -Compress),$utf8)
        return
    }
    $path=Join-Path $root 'beta/0.2.16/Nocturne_Manager_BETA_0.2.16.zip'
    $bundleHash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    $payload=[ordered]@{schema=1;channel='beta';version='0.2.16';bundleUrl='https://raw.githubusercontent.com/LusnaProd/Nocturne-Releases/main/beta/0.2.16/Nocturne_Manager_BETA_0.2.16.zip';sha256=$bundleHash;components=@([ordered]@{id='NocturneManager_01c870bb-c69b-4cdf-acbb-a3b6fed93db7';name='Nocturne Manager';kind='extension';version='0.2.16'},[ordered]@{id='NocturneLibraryTools_1dee6f01-8fac-4b2d-8390-d380b4e470aa';name='Nocturne Library Tools';kind='extension';version='0.8.0'})}
    $bytes=$utf8.GetBytes(($payload|ConvertTo-Json -Depth 6 -Compress))
    $sig=$rsa.SignData($bytes,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)
    if(-not $rsa.VerifyData($bytes,$sig,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)){throw 'Signature self-test failed.'}
    $envelope=@{payload=[Convert]::ToBase64String($bytes);signature=[Convert]::ToBase64String($sig)}
    [IO.File]::WriteAllText((Join-Path $root 'feeds/beta-v2.json'),($envelope|ConvertTo-Json -Compress),$utf8)
    Write-Host 'Signed beta feed verified.'
}finally{
    $rsa.Dispose()
    [Array]::Clear($raw,0,$raw.Length)
}
