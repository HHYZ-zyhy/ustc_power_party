地球空间科学学院
#include<bits/stdc++.h>
using namespace std;
void 5g(int t){//t表示剩余重投次数
	memset(b,0,sizeof(b));//b表示骰子是否被选用
	memset(c,0,sizeof(c));//c表示骰子是否需重投
	if(t==0){
		sum=0;//sum统计点数为6的骰子个数
		for(i=0;i<5;i++)
			if(a[i]==6) sum++;
		if(sum<2){
			int ma[5]={5,5,5,5,5};//ma依次统计最大点数对应骰子编号
			for(i=0;i<5;i++)
				for(j=0;j<5;j++)
					if(a[i]>a[ma[j]]){//a表示骰子对应点数
						for(k=j+1;k<5;k++)
							ma[k]=ma[k-1];
						ma[j]=i;break;
					}
			b[ma[0]]=b[ma[1]]=1;
		}else{
			sum=2;
			for(i=0;sum>0;i++)
				if(a[i]==6){
					sum--;
					b[i]=1;
				}
		}
		return;
	}
	for(i=0;i<5;i++)
		if(a[i]!=6) c[i]=1;
	ct();//ct()为重投函数
	5g(t-1);//进行重投后的重新选取
}
int main(){
}
