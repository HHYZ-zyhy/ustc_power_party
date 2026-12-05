少年班学院：
#include<bits/stdc++.h>
using namespace std;
void 1g(int t){//t表示剩余重投次数 
	memset(b,0,sizeof(b));//b表示骰子是否被选用 
	memset(c,0,sizeof(c));//c表示骰子是否需重投 
	if(a[0]==8||a[0]==7){//a表示骰子对应点数 
		b[0]=1;
		return;
	}
	if(t==0){
		int ma[3]={5,5,5},sum1,sum2;//ma依次统计最大点数对应骰子编号 
		for(i=0;i<5;i++){
			sum1+=a[i];
			for(j=0;j<3;j++)
				if(a[i]>a[ma[j]]){
					for(k=j+1;k<3;k++)
						ma[k]=ma[k-1];
					ma[j]=i;break;
				}
		}//sum1统计全选时的点数和 
		sum2=a[ma[0]]+a[ma[1]]+a[ma[2]];//sum2统计取前三时的点数和 
		if(sum1>1.5*sum2){
			if(sum1>3*a[ma[0]]){
				b[0]=b[1]=b[2]=b[3]=b[4]=1;
			}else{
				b[ma[0]]=1;
			}
		}else{
			if(a[ma[0]]>2*sum2){
				b[ma[0]]=1;
			}else{
				b[ma[0]]=b[ma[1]]=b[ma[2]]=1;
			}
		}//判断取1或3或5 
		return;
	}
	if(a[1]==6&&a[2]==6){
		c[0]=c[3]=c[4]=1;
		ct();
		1g(t-1);
		return;
	}
	if(a[1]==6){
		c[0]=c[2]=c[3]=c[4]=1;
		ct();
		1g(t-1);
		return;
	}
	if(a[2]==6){
		c[0]=c[1]=c[3]=c[4]=1;
		ct();
		1g(t-1);
		return;
	}//重投时的特殊判定,实际用处不大 
	if(a[0]<5) c[0]=1;
	for(i=1;i<5;i++)
		if(a[i]<4) c[i]=1;
	ct();//ct()为重投函数
	1g(t-1);//进行重投后的重新选取 
	return;
}
int main(){
} 
