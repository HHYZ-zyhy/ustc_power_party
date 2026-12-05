信息科学技术学院
#include<bits/stdc++.h>
using namespace std;
void 9g(int t){//t表示剩余重投次数
	memset(b,0,sizeof(b));//b表示骰子是否被选用
	memset(c,0,sizeof(c));//c表示骰子是否需重投
	int ma[5]={5,5,5,5,5};//ma依次统计最大点数对应骰子编号
	for(i=0;i<5;i++){
		for(j=0;j<5;j++)
			if(a[i]>a[ma[j]]){//a表示骰子对应点数
				for(k=j+1;k<5;k++)
					ma[k]=ma[k-1];
				ma[j]=i;break;
			}
	}
	if(t==0){
		for(i=0;i<4;i++)
			if(a[ma[i]]=a[ma[i+1]]) break;
		if(i==4){
			for(i=0;i<4;i++) b[ma[i]]=1;
			return;
		}else{
			b[ma[j]]=b[ma[j+1]]=1;
			sum1=a[ma[i]]+a[ma[i+1]];//sum1表示取对子时的点数和
			sum=2;//sum表示取对子后,剩余可取的骰子个数
			for(i=0;sum>0;i++)
				if(b[ma[i]]==0){
					sum--;b[ma[i]]=1;sum1+=a[ma[i]];
				}
			sum2=0;//sum2表示不取对子时的点数和
			for(i=0;i<4;i++) sum2+=a[ma[i]];
			if(sum1>sum2+4) return;
			memset(b,0,sizeof(b));
			for(i=0;i<4;i++) b[ma[i]]=1;
			return;
		}
	}
	if(a[0]<6) c[0]=1;
	if(a[1]<4) c[1]=1;
	if(a[2]<4) c[2]=1;
	if(a[3]<3) c[3]=1;
	if(a[4]<3) c[4]=1;
	ct();//ct()为重投函数
	9g(t-1);//进行重投后的重新选取
}
int main(){
}
