// SPDX-License-Identifier: MIT
// forge test -vvvv --fork-url https://api.zan.top/arb-one --match-test

pragma solidity 0.8.24;

import "../lib/forge-std/src/Test.sol";
import {PresaleTokens} from "../src/Presale.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";

contract MockToken is ERC20 {
    constructor(string memory name_, string memory symbol_) ERC20(name_, symbol_){

    }

    function mint(address to, uint256 value) external {
        require(to != address(0),"address cant be address 0");
        require( value > 0, "value must be bigger 0");
        _mint(to, value);
    }
}


contract PresaleTest is Test {

    PresaleTokens presale;
    MockToken mockToken;

    
    address admin = makeAddr("mi_admin_presale_unico_2026"); //  vm.addr(1)
    address RandomUser= vm.addr(2);
    address RandomUser2= vm.addr(4);
    address RandomToken = vm.addr(3);
    uint256 initialSupply  = 500e18; // 5 tokens
    uint256 maxSellingAmount = 15e18;
    uint256 maxAmountTokenPerUser=10e18; 
    address USDT  =0xFd086bC7CD5C481DCC9C85ebE478A1C0b69FCbb9;  
    address USDC  =0xaf88d065e77c8cC2239327C5EDb3A432268e5831;
    address dataFeedAddress  =0x639Fe6ab55C921f74e7fac1ee960C0B6293ba612;
    uint256 startingTime  =block.timestamp + 10 minutes; 
    uint256 endingTime  =block.timestamp + 1 days;

    uint256[][3] phases;

    function setUp() external {
        mockToken= new MockToken("mock","MK");
        address addressMockToken = address(mockToken);
        
        // establezco los precio en usd con 18 decimales
        uint256 tokensPerPhase= initialSupply/3;
        phases[0]=[tokensPerPhase,5e18, startingTime+10 days];
        phases[1]= [tokensPerPhase,10e18, startingTime+20 days];
        phases[2]= [tokensPerPhase,15e18, startingTime+30 days];

        presale= new PresaleTokens( addressMockToken , 
                            USDT ,
                            USDC,
                            admin, 
                            dataFeedAddress,
                            initialSupply, 
                            startingTime,
                            endingTime,
                            maxSellingAmount,
                            maxAmountTokenPerUser, 
                            phases);
    }

    function testMint() external {
        vm.startPrank(RandomUser);

        uint256 BalanceTokensAdminBefore= IERC20(address(mockToken)).balanceOf(admin);
        mockToken.mint(admin,initialSupply);
        uint256 BalanceTokensAdminAfter= IERC20(address(mockToken)).balanceOf(admin);

        assert(BalanceTokensAdminAfter ==500e18 );
        assert(BalanceTokensAdminBefore == 0);

        vm.stopPrank();
    }


    function testBuyTokensbeforeBeginingPresale() external {
        vm.startPrank(RandomUser);

        address stableToPay= USDT;
        uint256 amount= 1e6;

        vm.expectRevert("The presale hasn't started yet");
        presale.buyTokensWithStable(stableToPay, amount);

        vm.stopPrank();
    }

    function testBuyTokensAfterPresaleEnds() external {
        vm.startPrank(RandomUser);
        vm.warp(block.timestamp + 2 days);

        address stableToPay= USDT;
        uint256 amount= 1e6;
        
        vm.expectRevert("The presale has ended");
        presale.buyTokensWithStable(stableToPay, amount);


        vm.stopPrank();
    }


    function testBuyTokensWithPayTokenUnavailable() external {
        vm.startPrank(RandomUser);
        vm.warp(block.timestamp + 20 minutes);
        uint256 amount= 1e6;

        vm.expectRevert("Payment token unavailable");
        presale.buyTokensWithStable(RandomToken, amount);

        vm.stopPrank();
    }



    function testBuyTokensWithStableCorrectly() external { 
        vm.startPrank(RandomUser);

        deal(USDT,RandomUser, 10e6);
        vm.warp(block.timestamp + 20 minutes);
        address tokenPay = USDT;
        uint256 amount= 10e6; // con 10e6 USDT recibo 2e18 tokens


        uint256 balancePayTokeBefore = IERC20(tokenPay).balanceOf(address(presale));
        uint256 amountSoldBefore = presale.amountSold();
        uint256 UserBalnceBefore = presale.UserBalance(msg.sender);
        IERC20(tokenPay).approve(address(presale),amount);
        presale.buyTokensWithStable(tokenPay, amount);
        uint256 UserBalanceAfter = presale.UserBalance(RandomUser);
        uint256 amountSoldAfter = presale.amountSold();
        uint256 balancePayTokenAfter= IERC20(tokenPay).balanceOf(address(presale));


        assert(balancePayTokenAfter - balancePayTokeBefore == 10e6);
        assert (amountSoldAfter > amountSoldBefore );
        assert(UserBalanceAfter > UserBalnceBefore);


        vm.stopPrank();
    }


    function testCheckIfCurrentPhaseIs0() external {
        // el valor pasado por parametro deberia ser menor a supply/3 , que es el valor de tokens por fase
        // cambio a public la funcion checkCurrentPahse para poder testear 
        uint256 phase=presale.checkCurrentPhase(1e18); 
        assert(phase==0);
    }


    function testBuyMoreTokensThanAllowed() external {

        vm.startPrank(RandomUser);

        deal(USDT,RandomUser, 100e6);
        vm.warp(block.timestamp + 20 minutes);
        address tokenPay = USDT;
        uint256 amount= 60e6;


        IERC20(tokenPay).approve(address(presale),amount);
        vm.expectRevert("token limit per user exceeded");
        presale.buyTokensWithStable(tokenPay, amount);

        vm.stopPrank();

    }

    function testBuyExceedsMaxSellingAmount() external {

        vm.startPrank(RandomUser);

        deal(USDT,RandomUser, 40e6);
        vm.warp(block.timestamp + 20 minutes);
        address tokenPay = USDT;
        uint256 amount= 40e6;


        uint256 balancePayTokeBefore = IERC20(tokenPay).balanceOf(address(presale));
        uint256 amountSoldBefore = presale.amountSold();
        uint256 UserBalnceBefore = presale.UserBalance(msg.sender);
        IERC20(tokenPay).approve(address(presale),amount);
        presale.buyTokensWithStable(tokenPay, amount);
        uint256 UserBalanceAfter = presale.UserBalance(RandomUser);
        uint256 amountSoldAfter = presale.amountSold();
        uint256 balancePayTokenAfter= IERC20(tokenPay).balanceOf(address(presale));


        assert(balancePayTokenAfter - balancePayTokeBefore == 40e6);
        assert (amountSoldAfter > amountSoldBefore );
        assert(UserBalanceAfter > UserBalnceBefore);


        vm.stopPrank();


        vm.startPrank(RandomUser2);
        uint256 amount2= 40e6;
        deal(USDT,RandomUser2,amount2);
        
        
        IERC20(USDT).approve(address(presale),amount2);
        vm.expectRevert("presale tokens sold out");
        presale.buyTokensWithStable(USDT, amount2);

        vm.stopPrank();
   

    }
     
    function testBuyTokensWithEthCorrectly() external { 
        vm.startPrank(RandomUser);
        vm.deal(RandomUser,1 ether);

        uint256 amountToPay = 1e18/100 ; 
        
        uint256 UserBalanceEthBefore= RandomUser.balance;
        uint256 PresaleBalanceETH = address(presale).balance; 
        uint256 UserBalancetokensBefore = presale.UserBalance(RandomUser) ; 
        uint256 amountSoldBefore = presale.amountSold(); 

        presale.buyTokensWithEth{value:amountToPay}();

        uint256 amountSoldAfter = presale.amountSold(); 
        uint256 UserBalanceTokensAfter = presale.UserBalance(RandomUser);
        uint256 PresaleBalanceEthAfter = address(presale).balance;
        uint256 UserBalanceEthAfter = RandomUser.balance ; 

        assert(UserBalanceEthBefore - amountToPay == UserBalanceEthAfter);
        assert (PresaleBalanceETH + amountToPay == PresaleBalanceEthAfter);
        assert (UserBalanceTokensAfter > UserBalancetokensBefore);
        assert (amountSoldAfter > amountSoldBefore);

        vm.stopPrank();
    }



    function testClaimMoreTokensThanMaxUserBalance() external {
        vm.startPrank(RandomUser);

        deal(USDT,RandomUser, 10e6);
        vm.warp(block.timestamp + 20 minutes);
        address tokenPay = USDT;
        uint256 amount= 1e6;


        uint256 balancePayTokeBefore = IERC20(tokenPay).balanceOf(address(presale));
        uint256 amountSoldBefore = presale.amountSold();
        uint256 UserBalnceBefore = presale.UserBalance(msg.sender);
        IERC20(tokenPay).approve(address(presale),amount);
        presale.buyTokensWithStable(tokenPay, amount);
        uint256 UserBalanceAfter = presale.UserBalance(RandomUser);
        uint256 amountSoldAfter = presale.amountSold();
        uint256 balancePayTokenAfter= IERC20(tokenPay).balanceOf(address(presale));


        assert(balancePayTokenAfter - balancePayTokeBefore == 1e6);
        assert (amountSoldAfter > amountSoldBefore );
        assert(UserBalanceAfter > UserBalnceBefore);


        uint256 claimAmount= 3e17;
        vm.expectRevert("Balance not enougth");
        presale.claimTokens(claimAmount);


        vm.stopPrank();

    }


    function testBlacklistedUserBuytokensWithStable() external {
        vm.prank(admin);
        presale.addBlackList(RandomUser);

        vm.startPrank(RandomUser);

        deal(USDT,RandomUser, 10e6);
        vm.warp(block.timestamp + 20 minutes);
        address tokenPay = USDT;
        uint256 amount= 1e6;


        vm.expectRevert("you cannot buy tokens");
        presale.buyTokensWithStable(tokenPay, amount);



        vm.stopPrank();

    }


    function testClaimTokensEarly() external {
        vm.startPrank(RandomUser);

        deal(USDT,RandomUser, 10e6);
        vm.warp(block.timestamp + 20 minutes);
        address tokenPay = USDT;
        uint256 amount= 1e6;


        uint256 balancePayTokeBefore = IERC20(tokenPay).balanceOf(address(presale));
        uint256 amountSoldBefore = presale.amountSold();
        uint256 UserBalnceBefore = presale.UserBalance(msg.sender);
        IERC20(tokenPay).approve(address(presale),amount);
        presale.buyTokensWithStable(tokenPay, amount);
        uint256 UserBalanceAfter = presale.UserBalance(RandomUser);
        uint256 amountSoldAfter = presale.amountSold();
        uint256 balancePayTokenAfter= IERC20(tokenPay).balanceOf(address(presale));


        assert(balancePayTokenAfter - balancePayTokeBefore == 1e6);
        assert (amountSoldAfter > amountSoldBefore );
        assert(UserBalanceAfter > UserBalnceBefore);



        vm.warp(block.timestamp + 40 minutes);
        uint256 claimAmount= 1e17;
        vm.expectRevert("You cannot claim tokens yet");
        presale.claimTokens(claimAmount);


        vm.stopPrank();
    }


    function testAddUserBlackList() external {
        vm.startPrank(admin); 
        bool statusBefore=presale.isInBlackList(RandomUser);
        presale.addBlackList(RandomUser);
        bool statusAfter= presale.isInBlackList(RandomUser);


        assert(statusBefore==false);
        assert(statusAfter== true);

        vm.stopPrank();
    }


    function testRemoveUserBlackList() external {
        vm.startPrank(admin); 
        bool statusBefore=presale.isInBlackList(RandomUser);
        presale.addBlackList(RandomUser);
        bool statusAfter= presale.isInBlackList(RandomUser);

        presale.removeBlackList(RandomUser);
        bool statusAfter2= presale.isInBlackList(RandomUser);

        assert(statusBefore==false);
        assert(statusAfter== true);
        assert(statusAfter2== false);

        vm.stopPrank();
    }

    function testWithrawETH() external{
        vm.startPrank(RandomUser);
        vm.deal(RandomUser,1 ether);

        uint256 amountToPay = 1e18/100 ; 
        
        uint256 UserBalanceEthBefore= RandomUser.balance;
        uint256 PresaleBalanceETH = address(presale).balance; 
        uint256 UserBalancetokensBefore = presale.UserBalance(RandomUser) ; 
        uint256 amountSoldBefore = presale.amountSold(); 

        presale.buyTokensWithEth{value:amountToPay}();

        uint256 amountSoldAfter = presale.amountSold(); 
        uint256 UserBalanceTokensAfter = presale.UserBalance(RandomUser);
        uint256 PresaleBalanceEthAfter = address(presale).balance;
        uint256 UserBalanceEthAfter = RandomUser.balance ; 

        assert(UserBalanceEthBefore - amountToPay == UserBalanceEthAfter);
        assert (PresaleBalanceETH + amountToPay == PresaleBalanceEthAfter);
        assert (UserBalanceTokensAfter > UserBalancetokensBefore);
        assert (amountSoldAfter > amountSoldBefore);

        vm.stopPrank();


        vm.startPrank(admin);
        
       
        uint256 balanceEthContractBefore= address(presale).balance;
        uint256 balanceEthAdminBefore= admin.balance ;
        presale.withrawETH();
        uint256 balanceEthContractAfter= address(presale).balance;
        uint256 balanceEthAdminAfter=admin.balance ; 

       
        assertEq(balanceEthContractAfter,0);
        assertEq(balanceEthAdminAfter, balanceEthAdminBefore+ balanceEthContractBefore);

        vm.stopPrank();
    }

    function testWithrawStable() external {
        deal(USDT, address(presale),100);

        vm.startPrank(admin);

        uint256 balanceUsdtPresaleBefore=IERC20(USDT).balanceOf(address(presale)) ;
        uint256 balanceUsdtAdminBefore= IERC20(USDT).balanceOf(admin);
        presale.withrawStable(USDT);
        uint256 balanceUsdtPresaleAfter= IERC20(USDT).balanceOf(address(presale)) ;
        uint256 balanceUsdtAdminAfter= IERC20(USDT).balanceOf(admin);


        assertEq(balanceUsdtPresaleAfter,0);
        assertEq(balanceUsdtAdminAfter,balanceUsdtAdminBefore + balanceUsdtPresaleBefore);

        vm.stopPrank();
    }

    }





        
        
