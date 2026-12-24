# CONTRATO DE PREVENTA DE TOKENS EN ARBITRUM ONE
El contrato permite acceder a la compra de tokens mediante ETH, USDT Y USDC, se utilizan oraculos de Chainlink para traer el precio actual de ETH.

## Principales Características
La preventa cuenta con 3 fases, en cada una de ellas el precio de los tokens varia. El contrato permite establecer las fechas de inicio y finalización de la preventa. 
Los usuarios tienen un limite de tokens que pueden comprar, el contrato cuenta con una funcion encargada de traer el precio de ETH/USD, para ello utiliza oraculos de Chainlink.
Además cuenta con funcionalidades de retiro de fondos de ETH y stableCoins , habilitadas únicamente para el propietario del contrato. 

## Arquitectura/Contratos
```text
src
|_Interfaces
|  |_IAggregator.sol    # Interfaz con funciones del contrato DataFeeds de Chainlink
|_Presale.sol           # Contrato principal de la preventa

test
|_Presale.t.sol         # Tests unitarios y de integracion en fork de Arbitrum
```

## Funciones

|Funciones|Acceso|Descripción|
|:---|:---|:---|
|`function checkCurrentPhase(uint256 amount)`|internal| Devuelve el valor de fase actual en la que se encuentra la Presale.|
|`function buyTokensWithStable(address stableToPay,uint256 amount)`|external|Permite comprar tokens usando USDT o USDC.|
|`function getETHprice()`|internal| Trae el precio de ETH actual en USD desde oraculos de Chainlink.|
|`function buyTokensWithEth()`|external| Permite comprar tokens con ETH.|
|`function claimTokens(uint256 amount)`|external| Retirar tokens previamente comprados.|
|`function addBlackList(address addressNotAllow)`|onlyOwner| Añadir una `address` a la lista negra.|
|`function deleteBlackList(address addressAllow)`|onlyOwner| Quitar una `address` de la lista negra.| 
|`function withrawETH()`|onlyOwner| Retira el balance acumulado en ETH hacia la direccion del `admin`.|
|`function withrawStable(address addressToken)`|onlyOwner| Retira balance acumulado en USDT o USDC hacia la direccion del `admin`.| 

## Requisitos previos e Instalación
- Foundry (forge, cast, anvil)
- URL de RPC para Arbitrum One (ejemplo: https://arb1.arbitrum.io/rpc)

## Instalación
1. Clonar repositorio
```Bash 
git clone https://github.com/PabloSalinas2/Presale.git
cd Presale
```

2. Instalar dependencias:
```Bash
forge install
```

## Comandos Principales
### Compilar
```Bash
forge build
``` 
### Ejecutar Tests (en fork de Arbitrum One)
```Bash
forge test 
```
### Reporte de gas

```Bash
forge test --gas-report
```
### Formatear código
```Bash
forge fmt
```
### Despliegue
```Bash
forge script script/Deploy.s.sol --rpc-url $RPC_URL --broadcast
```

## Seguridad

- Los retiros de ETH utilizan .call{value: amount}(""), verificando el valor booleano `success`
- Las funciones administrativas estan restringidas mediante el modifier `onlyOwner`
- Las funciones siguen el patron CEI para evitar ataques del tipo reentrancy.
- Aviso: Este proyecto esta realizado con fines de aprendizaje y no ha sido auditado. No utilizar en producción con fondos reales sin auditoria previa.

## Licencia 
MIT 





