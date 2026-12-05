化学与材料科学学院；
#include<bits/stdc++.h>
using namespace std;
void 4g(int t){//t表示剩余重投次数
	memset(b,0,sizeof(b));//b表示骰子是否被选用
	memset(c,0,sizeof(c));//c表示骰子是否需重投
	if(t==0){
		int ma[5]={5,5,5,5,5};//ma依次统计最大点数对应骰子编号
		for(i=0;i<5;i++){
			for(j=0;j<5;j++)
				if(a[i]>a[ma[j]]){//a表示骰子对应点数
					for(k=j+1;k<5;k++)
						ma[k]=ma[k-1];
					ma[j]=i;break;
				}
		}
		sum=0;//sum统计点数为偶数的骰子个数
		for(i=0;i<5;i++)
			if(a[ma[i]]%2==0) sum++;
		if(fl==1||sum<4){//fl表示骰子是否均已满级
			for(i=0;i<4;i++)
				b[ma[i]]=1;
		}else{
			sum=4;
			for(i=0;sum>0;i++)
				if(a[ma[i]]%2==0){
					b[ma[i]]=1;sum--;
				}
		}
		return;
	}
	if(fl==1){
		for(i=0;i<5;i++)
			if(2*a[i]<=d[i])//d[i]表示该骰子面数
				c[i]=1;
		ct();//ct()为重投函数
		4g(t-1);//进行重投后的重新选取
		return;
	}
	for(i=0;i<5;i++)
		if(a[i]%2!=0||3*a[i]<d[i]*2) c[i]=1;
	ct();4g(t-1);return;
}
int main(){
}
