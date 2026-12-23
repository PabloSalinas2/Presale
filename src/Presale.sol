//SPDX-License-Identifier: MIT

pragma solidity 0.8.24;

import "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import "src/Interfaces/IAggregator.sol";
import "lib/openzeppelin-contracts/contracts/token/ERC20/utils/SafeERC20.sol";



contract PresaleTokens is Ownable{
    using SafeERC20 for IERC20;

    uint256 public initialSupply;
    uint256 public maxAmountTokenPerUser;
    uint256 public amountSold;
    uint256 public currentPhase;
    uint256 public maxSellingAmount;
    uint256 public startingTime;
    uint256 public endingTime;
    uint256[][3] public phases;
    address public mockToken;
    address public USDT;
    address public USDC;
    address public dataFeedAddress;
    address public  admin;
    mapping(address => bool) public isInBlackList;
    mapping(address => uint256) public UserBalance;
    
    
    event WitrawTokens(address user , uint256 amount);
    event AddBlackList(address addressAddToblacklist);
    event DeleteBlackList(address deleteFromBlackList);
    event BuyTokensWithStable_(address addressBuyer, uint256 amount);
    event BuyTokensWithEth_(address addressBuyer, uint256 amount);
    //event PriceEth_(int256 priceETH);

    constructor(address mockToken_ , address USDT_ ,address USDC_,address admin_, address dataFeedAddress_,uint256 initialSupply_, uint256 startingTime_,uint256 endingTime_,uint256 maxSellingAmount_,uint256 maxAmountTokenPerUser_, uint256[][3] memory phases_) Ownable(admin_){
        initialSupply= initialSupply_;
        mockToken= mockToken_;
        USDT= USDT_;
        USDC= USDC_;
        phases= phases_;
        startingTime= startingTime_;
        endingTime=endingTime_;
        maxAmountTokenPerUser=maxAmountTokenPerUser_;
        dataFeedAddress= dataFeedAddress_;
        admin= admin_;
        maxSellingAmount= maxSellingAmount_;
    }
    
    /**
     * @dev this function return the number of current phase 
     * @param amount : amount tokens that user buy
     */
    function checkCurrentPhase(uint256 amount) public returns(uint256 phase) {
        // los valores de la matriz no son valores fijos, sino son valores "cuando llegue A " 
        if(amountSold + amount >= phases[currentPhase][0] || (block.timestamp > phases[currentPhase][2]) && currentPhase < 3){
            currentPhase ++;
            phase= currentPhase ;
        }
        else {
            phase= currentPhase;
        }
 
    }


    /**
     * 
     * @param stableToPay address of stablecoin wich user pay tokens
     * @param amount amount  stablecoin to pay 
     */
    function buyTokensWithStable(address stableToPay,uint256 amount) external {
        require(amount > 0);
        // verificar que la prevente haya comenzado 
        require(block.timestamp >= startingTime, "The presale hasn't started yet");
        // no permitir comprar si la preventa termino
        require(block.timestamp < endingTime, "The presale has ended");
        // verificar que el que compre no sea un usuario que esta en lista negra
        require(isInBlackList[msg.sender]==false,"you cannot buy tokens");
        // verificar que el token con el que se esta comprando sea usdt o usdc
        require(stableToPay == USDT ||  stableToPay == USDC, "Payment token unavailable" );
        
        // calcular la cantidad de tokens a recibir / quiero que me devuelva 18 decimales 
        uint256 amountTokensToReceive = (amount *10**(18 - ERC20(stableToPay).decimals()) * 1e18) / phases[currentPhase][1]; 
        checkCurrentPhase(amountTokensToReceive);
        // actualizar Balance de Usuario
        UserBalance[msg.sender]+=amountTokensToReceive;

        // actualizar cantidad de tokens vendidos
        amountSold += amountTokensToReceive;
        require(UserBalance[msg.sender] <= maxAmountTokenPerUser,"token limit per user exceeded");
        require(amountSold <=maxSellingAmount,"presale tokens sold out");
        

        // transferir los tokens de pago
        IERC20(USDT).transferFrom(msg.sender,address(this),amount);

        //emitir evento
        emit BuyTokensWithStable_(msg.sender , amountTokensToReceive);

        
    }

    /**
     * @dev this function returns ETH price from chainlink
     */
    function getETHprice() internal view  returns(uint256){
        (,int256 price,,,)=IAggregator(dataFeedAddress).latestRoundData(); // eth en arbitrum tiene 8 decimales
        price = price * (10**10); 
        uint256 priceEth = uint256(price);
        return priceEth;  // devuelve el precio con 18 decimales
    }



    function buyTokensWithEth() external payable {
        require(isInBlackList[msg.sender]==false, "You cannot buy tokens");
        require(msg.value>0);
       

        uint256 usdToreceive= msg.value * getETHprice() / 1e18;  // mag.value tiene 18 decimales , 18 + 18 - 18 

        // calcular la cantidad de tokens a recibir 
        uint256 amountTokensToReceive = usdToreceive *10**18 / phases[currentPhase][1]; //18 + 18 - 18
        checkCurrentPhase(amountTokensToReceive);

        // actualizar Balance de Usuario
        UserBalance[msg.sender]+=amountTokensToReceive;

        // actualizar cantidad de tokens vendidos
        amountSold += amountTokensToReceive;
        require(amountSold <=maxSellingAmount,"presale tokens sold out");
        require(UserBalance[msg.sender] <= maxAmountTokenPerUser,"token limit per user exceeded");

        emit BuyTokensWithEth_(msg.sender, amountTokensToReceive); 



    }

    /**
     * 
     * @param amount : amount tokens to claim
     */
    function claimTokens(uint256 amount) external {
        // que la cantidad a retirar sea menor o igual que el balance del usuario
        require(amount <= UserBalance[msg.sender],"Balance not enougth");
        // que el periodo de preventa no haya terminado
        require(endingTime-startingTime < endingTime - block.timestamp,"You cannot claim tokens yet");
        // actualizar UserBalance
        UserBalance[msg.sender]-=amount;
        //Enviar tokens a la direccion que se pase por parametro (transfer / safeTransfer)
        IERC20(mockToken).safeTransferFrom(admin,msg.sender,amount);
        // emitir evento de retiro
        emit WitrawTokens(msg.sender, amount);
    }

    receive() payable external {

    }

    /**
     * @param addressNotAllow : user address to be blocked
     */
    function addBlackList(address addressNotAllow) external onlyOwner {
        // agregar a direccion a un mapping de booleanos, si la direccion apunta a un 0 esta
        isInBlackList[addressNotAllow]=true;
        // emitir evento de blacklisteo
        emit AddBlackList(addressNotAllow);
    }

    /**
     * @param addressAllow  user address to be unblocked
     */
    function deleteBlackList(address addressAllow ) external onlyOwner {
        // cambiar el valor del mapping a permitido
        isInBlackList[addressAllow]=false;
        // emitir evento de quitar de blacklist
        emit DeleteBlackList(addressAllow);
    }



    function withrawETH() external onlyOwner {
        uint256 amountToWithraw = address(this).balance; 
        (bool success,)=admin.call{value: amountToWithraw}("");
        require(success);
        
    }


    /**
     * @param addressToken token addres to be withrawn
     */
    function withrawStable(address addressToken) external onlyOwner {
        require(addressToken==USDT || addressToken ==USDC,"Invalid token");

        uint256 amount= IERC20(addressToken).balanceOf(address(this));
        require(amount > 0);
        IERC20(addressToken).safeTransfer(admin,amount);
       
    }
}

