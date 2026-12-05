数学科学学院：
#include<bits/stdc++.h>
using namespace std;
void 2g(int t){//t表示剩余重投次数
	memset(b,0,sizeof(b));//b表示骰子是否被选用 
	memset(c,0,sizeof(c));//c表示骰子是否需重投 
	int sum=5;//sum统计4的个数 
	for(i=0;i<5;i++)
		if(a[i]!=4){//a表示骰子对应点数 
			c[i]=1;sum--;
		}
	if(sum>=m){//m为当前攻击等级 
		sum=m;
		for(i=0;sum>0;i++)
			if(a[i]=4){
				b[i]=1;sum--;
			}
		return;
	}
	if(t==0){
		int ma[5]={5,5,5,5,5};//ma依次统计最大点数对应骰子编号
		for(i=0;i<5;i++){
			for(j=0;j<5;j++)
				if(a[i]>a[ma[j]]){
					for(k=j+1;k<5;k++)
						ma[k]=ma[k-1];
					ma[j]=i;break;
				}
		}
		for(i=1;i<=m;i++) b[ma[i]]=1;
		return;
	}
	ct();//ct()为重投函数
	2g(t-1);//进行重投后的重新选取
}
int main(){
} 
