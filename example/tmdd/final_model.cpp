$PROB TMDD sim (mrgsolve translation of the frozen control stream by stage 2)
$PARAM TVCL = 0.24506429158600, TVVC = 5.47853508600000, TVKSS = 5.02348582844000, TVKDEG = 0.01807563068110, TVRSS = 9.95352607647000, TVKINT = 0.00959174197845
$CMT CENTRAL RECEPTOR
$OMEGA @block
0.225158136215
0.000000000000 0.190953569903
0.000000000000 0.000000000000 0.321815319054
$SIGMA
0.268760438162
0.00106076611569
$MAIN
double CL = (TVCL * exp(ETA(1)));
double VC = (TVVC * exp(ETA(2)));
double KSS = (TVKSS * exp(ETA(3)));
double KDEG = TVKDEG;
double RSS = TVRSS;
double KSYN = (KDEG * RSS);
double KINT = TVKINT;
RECEPTOR_0 = RSS;
$ODE
double LTOT = (CENTRAL / VC);
double RTOT = RECEPTOR;
double DISCR = ((LTOT - RTOT) - KSS);
double L = (0.5 * ((DISCR + sqrt(fmax(0.0,(pow(DISCR,2.0) + ((4.0 * KSS) * LTOT)))))));
double P = ((RTOT * L) / ((KSS + L)));
double R = ((RTOT * KSS) / ((KSS + L)));
dxdt_CENTRAL = (((-CL) * L) - ((KINT * P) * VC));
dxdt_RECEPTOR = ((KSYN - (KDEG * R)) - (KINT * P));
$TABLE
LTOT = (CENTRAL / VC);
RTOT = RECEPTOR;
double LFREE = (0.5 * (((((LTOT - RTOT) - KSS)) + sqrt((pow((((LTOT - RTOT) - KSS)),2.0) + ((4.0 * KSS) * LTOT))))));
double IPRED = log(((LFREE > 0.0) ? LFREE : 0.0001));
double IPRED_TARGET = log(((RTOT > 0.0) ? RTOT : 0.0001));
double DV_L = IPRED + (CENTRAL > 0.0 ? EPS(1) : 0.0);
double DV_R = IPRED_TARGET + (RTOT > 0.0 ? EPS(2) : 0.0);
$CAPTURE IPRED IPRED_TARGET DV_L DV_R
