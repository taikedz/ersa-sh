# Easy-RSA.sh

Tool for short-handing easy-rsa with YAML definitions. Requires Easy RSA and python3 virtual environmnts with pip

On Ubuntu install via `sudo apt-get install easy-rsa python3 python3-venv python3-pip`


## ersash.yaml

A YAML file containing the Certificate Authority's identifying information. For example

```yaml
authority:
  country: GB
  province: Scotland
  city: Edinburgh
  org: Axample.com
  email: admin@axample.com
  ou: "Axample EasyRSA SH Helper"
```

## Workflow

### Create the CA

Create a new folder where your CA will live, switch into it and run the setup commands.

```sh
mkdir my-ca
cd my-ca

nano ersash.yaml # add the required keys
ersa.sh test-vars # test the content before proceeding

ersa.sh init

# Done!
```

### Create a certificate signing request

On a recipient server that wants to host HTTPS, you can use ErsaSh to generate the CSR

```sh
ersa.sh csr here.lan
```

This will produce a key and a certificate signing request (regenerating CSR from existing key not yet implemented)

Send the CSR to the Certificate Authority operator

### Signing a certificate signing request

Use the `sign` operation with the CSR file, and a name to store it under

```sh
ersa.sh sign ./here.lan.csr herelan-site
```

You can resign it again at a later date

```sh
ersa.sh re-sign herelan-site
```

